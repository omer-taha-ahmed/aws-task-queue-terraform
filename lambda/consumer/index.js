/**
 * =============================================================================
 * CONSUMER LAMBDA FUNCTION
 * =============================================================================
 * 
 * PURPOSE:
 * - Triggered automatically by SQS (event source mapping)
 * - Processes tasks from the queue
 * - Updates task status in DynamoDB
 * - Sends notification via SNS when complete
 * 
 * FLOW:
 * SQS → Consumer Lambda → DynamoDB Update + SNS Notification
 * 
 * KEY CONCEPT: SQS Event Source Mapping
 * - Lambda automatically polls SQS for messages
 * - Receives batches of messages (up to 10)
 * - Must process all messages or none are deleted
 * 
 * =============================================================================
 */

const { DynamoDBClient } = require('@aws-sdk/client-dynamodb');
const { DynamoDBDocumentClient, UpdateCommand, GetCommand } = require('@aws-sdk/lib-dynamodb');
const { SNSClient, PublishCommand } = require('@aws-sdk/client-sns');

// Initialize AWS clients
const dynamoClient = new DynamoDBClient({});
const docClient = DynamoDBDocumentClient.from(dynamoClient);
const snsClient = new SNSClient({});

// Environment variables
const TABLE_NAME = process.env.DYNAMODB_TABLE;
const SNS_TOPIC_ARN = process.env.SNS_TOPIC_ARN;

/**
 * Simulate task processing
 * In a real system, this would do actual work:
 * - Process payments
 * - Send emails
 * - Generate reports
 * - Call external APIs
 */
async function processTask(task) {
    console.log(`Processing task: ${task.taskId}`);

    // Simulate processing time (1-3 seconds)
    const processingTime = Math.floor(Math.random() * 2000) + 1000;
    await new Promise(resolve => setTimeout(resolve, processingTime));

    // Simulate occasional failures (10% chance) for testing DLQ
    // Comment this out in production!
    // if (Math.random() < 0.1) {
    //     throw new Error('Simulated processing failure');
    // }

    return {
        success: true,
        processingTimeMs: processingTime,
        processedAt: new Date().toISOString()
    };
}

/**
 * Update task status in DynamoDB
 */
async function updateTaskStatus(taskId, status, processingResult) {
    const now = new Date().toISOString();

    await docClient.send(new UpdateCommand({
        TableName: TABLE_NAME,
        Key: { taskId },
        UpdateExpression: 'SET #status = :status, updatedAt = :updatedAt, processingResult = :result',
        ExpressionAttributeNames: {
            '#status': 'status'  // 'status' is a reserved word in DynamoDB
        },
        ExpressionAttributeValues: {
            ':status': status,
            ':updatedAt': now,
            ':result': processingResult
        }
    }));

    console.log(`Task ${taskId} status updated to: ${status}`);
}

/**
 * Get task details from DynamoDB
 */
async function getTask(taskId) {
    const result = await docClient.send(new GetCommand({
        TableName: TABLE_NAME,
        Key: { taskId }
    }));
    return result.Item;
}

/**
 * Send notification via SNS
 */
async function sendNotification(task, result) {
    const message = {
        type: 'TASK_COMPLETED',
        taskId: task.taskId,
        title: task.title,
        status: 'completed',
        processingTimeMs: result.processingTimeMs,
        processedAt: result.processedAt
    };

    await snsClient.send(new PublishCommand({
        TopicArn: SNS_TOPIC_ARN,
        Subject: `Task Completed: ${task.title}`,
        Message: JSON.stringify(message, null, 2),
        MessageAttributes: {
            'eventType': {
                DataType: 'String',
                StringValue: 'TASK_COMPLETED'
            }
        }
    }));

    console.log(`Notification sent for task: ${task.taskId}`);
}

/**
 * Main Lambda handler
 * 
 * IMPORTANT: SQS triggers provide an array of records
 * Each record is a message from the queue
 */
exports.handler = async (event) => {
    console.log('Consumer Lambda invoked');
    console.log('Received', event.Records.length, 'messages from SQS');

    // Track failed messages for partial batch failure
    const batchItemFailures = [];

    // Process each message in the batch
    for (const record of event.Records) {
        const messageId = record.messageId;

        try {
            console.log(`Processing message: ${messageId}`);

            // Parse the SQS message body
            const messageBody = JSON.parse(record.body);
            const { taskId } = messageBody;

            if (!taskId) {
                console.error('Message missing taskId:', messageBody);
                continue; // Skip invalid messages
            }

            // Get task details from DynamoDB
            const task = await getTask(taskId);
            if (!task) {
                console.error(`Task not found: ${taskId}`);
                continue;
            }

            // Update status to "processing"
            await updateTaskStatus(taskId, 'processing', null);

            // Process the task
            const result = await processTask(task);

            // Update status to "completed"
            await updateTaskStatus(taskId, 'completed', result);

            // Send notification
            await sendNotification(task, result);

            console.log(`Successfully processed task: ${taskId}`);

        } catch (error) {
            console.error(`Error processing message ${messageId}:`, error);

            // Report failure for partial batch failure handling
            // This allows successfully processed messages to be deleted
            // while failed messages return to the queue for retry
            batchItemFailures.push({
                itemIdentifier: messageId
            });
        }
    }

    // Return partial batch failure response
    // SQS will only retry failed messages, not the entire batch
    return {
        batchItemFailures
    };
};
