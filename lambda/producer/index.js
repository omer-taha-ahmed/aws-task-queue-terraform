/**
 * =============================================================================
 * PRODUCER LAMBDA FUNCTION
 * =============================================================================
 * 
 * PURPOSE:
 * - Receives task creation requests from API Gateway
 * - Stores task in DynamoDB with status "queued"
 * - Sends task to SQS for async processing
 * 
 * FLOW:
 * API Gateway → Producer Lambda → DynamoDB + SQS
 * 
 * =============================================================================
 */

const { DynamoDBClient } = require('@aws-sdk/client-dynamodb');
const { DynamoDBDocumentClient, PutCommand } = require('@aws-sdk/lib-dynamodb');
const { SQSClient, SendMessageCommand } = require('@aws-sdk/client-sqs');

// Initialize AWS clients
const dynamoClient = new DynamoDBClient({});
const docClient = DynamoDBDocumentClient.from(dynamoClient);
const sqsClient = new SQSClient({});

// Environment variables (set by Terraform)
const TABLE_NAME = process.env.DYNAMODB_TABLE;
const QUEUE_URL = process.env.SQS_QUEUE_URL;

/**
 * Generate a unique task ID
 * Uses timestamp + random string for uniqueness
 */
function generateTaskId() {
    const timestamp = Date.now().toString(36);
    const randomPart = Math.random().toString(36).substring(2, 10);
    return `task-${timestamp}-${randomPart}`;
}

/**
 * Create CORS headers for API responses
 */
function createResponse(statusCode, body) {
    return {
        statusCode,
        headers: {
            'Content-Type': 'application/json',
            'Access-Control-Allow-Origin': '*',
            'Access-Control-Allow-Headers': 'Content-Type',
            'Access-Control-Allow-Methods': 'POST, OPTIONS'
        },
        body: JSON.stringify(body)
    };
}

/**
 * Main Lambda handler
 */
exports.handler = async (event) => {
    console.log('Producer Lambda invoked');
    console.log('Event:', JSON.stringify(event, null, 2));

    try {
        // Parse request body
        const body = typeof event.body === 'string'
            ? JSON.parse(event.body)
            : event.body;

        // Validate required fields
        if (!body || !body.title) {
            return createResponse(400, {
                success: false,
                error: 'Missing required field: title'
            });
        }

        // Generate unique task ID
        const taskId = generateTaskId();
        const now = new Date().toISOString();
        const createdDate = now.split('T')[0]; // YYYY-MM-DD for GSI

        // Calculate expiration time (30 days from now for TTL)
        const expiresAt = Math.floor(Date.now() / 1000) + (30 * 24 * 60 * 60);

        // Create task object
        const task = {
            taskId,
            title: body.title,
            description: body.description || '',
            priority: body.priority || 'medium',
            status: 'queued',
            createdAt: now,
            createdDate,
            updatedAt: now,
            expiresAt, // For DynamoDB TTL
            metadata: body.metadata || {}
        };

        console.log('Creating task:', task);

        // Step 1: Store in DynamoDB
        await docClient.send(new PutCommand({
            TableName: TABLE_NAME,
            Item: task
        }));
        console.log('Task stored in DynamoDB');

        // Step 2: Send to SQS for processing
        const sqsMessage = await sqsClient.send(new SendMessageCommand({
            QueueUrl: QUEUE_URL,
            MessageBody: JSON.stringify({
                taskId: task.taskId,
                action: 'process',
                timestamp: now
            }),
            // Message attributes for filtering (optional)
            MessageAttributes: {
                'priority': {
                    DataType: 'String',
                    StringValue: task.priority
                },
                'taskType': {
                    DataType: 'String',
                    StringValue: 'standard'
                }
            }
        }));
        console.log('Task sent to SQS. MessageId:', sqsMessage.MessageId);

        // Return success response
        return createResponse(201, {
            success: true,
            message: 'Task created and queued for processing',
            task: {
                taskId: task.taskId,
                title: task.title,
                status: task.status,
                createdAt: task.createdAt
            },
            sqsMessageId: sqsMessage.MessageId
        });

    } catch (error) {
        console.error('Error creating task:', error);
        return createResponse(500, {
            success: false,
            error: 'Internal server error',
            details: error.message
        });
    }
};
