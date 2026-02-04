/**
 * =============================================================================
 * GET TASKS LAMBDA FUNCTION
 * =============================================================================
 * 
 * PURPOSE:
 * - Retrieves tasks from DynamoDB for the frontend dashboard
 * - Supports listing all tasks or getting a specific task
 * - Uses GSI for filtering by status
 * 
 * ENDPOINTS:
 * GET /tasks - List all tasks
 * GET /tasks?status=queued - Filter by status
 * GET /tasks/{taskId} - Get specific task
 * 
 * =============================================================================
 */

const { DynamoDBClient } = require('@aws-sdk/client-dynamodb');
const { DynamoDBDocumentClient, ScanCommand, GetCommand, QueryCommand } = require('@aws-sdk/lib-dynamodb');

// Initialize AWS clients
const dynamoClient = new DynamoDBClient({});
const docClient = DynamoDBDocumentClient.from(dynamoClient);

// Environment variables
const TABLE_NAME = process.env.DYNAMODB_TABLE;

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
            'Access-Control-Allow-Methods': 'GET, OPTIONS'
        },
        body: JSON.stringify(body)
    };
}

/**
 * Get a single task by ID
 */
async function getTaskById(taskId) {
    const result = await docClient.send(new GetCommand({
        TableName: TABLE_NAME,
        Key: { taskId }
    }));
    return result.Item;
}

/**
 * Get tasks filtered by status using GSI
 */
async function getTasksByStatus(status) {
    const result = await docClient.send(new QueryCommand({
        TableName: TABLE_NAME,
        IndexName: 'StatusIndex',
        KeyConditionExpression: '#status = :status',
        ExpressionAttributeNames: {
            '#status': 'status'
        },
        ExpressionAttributeValues: {
            ':status': status
        },
        ScanIndexForward: false, // Sort by createdDate descending
        Limit: 100
    }));
    return result.Items;
}

/**
 * Get all tasks (scan)
 * Note: Scan is expensive for large tables, but fine for demo
 */
async function getAllTasks() {
    const result = await docClient.send(new ScanCommand({
        TableName: TABLE_NAME,
        Limit: 100
    }));

    // Sort by createdAt descending
    return result.Items.sort((a, b) =>
        new Date(b.createdAt) - new Date(a.createdAt)
    );
}

/**
 * Get statistics about tasks
 */
async function getTaskStats() {
    const tasks = await getAllTasks();

    const stats = {
        total: tasks.length,
        byStatus: {},
        byPriority: {}
    };

    for (const task of tasks) {
        // Count by status
        stats.byStatus[task.status] = (stats.byStatus[task.status] || 0) + 1;

        // Count by priority
        stats.byPriority[task.priority] = (stats.byPriority[task.priority] || 0) + 1;
    }

    return stats;
}

/**
 * Main Lambda handler
 */
exports.handler = async (event) => {
    console.log('Get Tasks Lambda invoked');
    console.log('Event:', JSON.stringify(event, null, 2));

    try {
        // Parse path parameters
        const pathParameters = event.pathParameters || {};
        const queryParameters = event.queryStringParameters || {};
        const taskId = pathParameters.taskId;

        // Route: GET /tasks/{taskId} - Get specific task
        if (taskId) {
            console.log(`Getting task by ID: ${taskId}`);
            const task = await getTaskById(taskId);

            if (!task) {
                return createResponse(404, {
                    success: false,
                    error: 'Task not found'
                });
            }

            return createResponse(200, {
                success: true,
                task
            });
        }

        // Route: GET /tasks?status=xxx - Filter by status
        if (queryParameters.status) {
            console.log(`Getting tasks by status: ${queryParameters.status}`);
            const tasks = await getTasksByStatus(queryParameters.status);

            return createResponse(200, {
                success: true,
                count: tasks.length,
                tasks
            });
        }

        // Route: GET /tasks?stats=true - Get statistics
        if (queryParameters.stats === 'true') {
            console.log('Getting task statistics');
            const stats = await getTaskStats();

            return createResponse(200, {
                success: true,
                stats
            });
        }

        // Route: GET /tasks - List all tasks
        console.log('Getting all tasks');
        const tasks = await getAllTasks();

        return createResponse(200, {
            success: true,
            count: tasks.length,
            tasks
        });

    } catch (error) {
        console.error('Error getting tasks:', error);
        return createResponse(500, {
            success: false,
            error: 'Internal server error',
            details: error.message
        });
    }
};
