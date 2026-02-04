/**
 * =============================================================================
 * REPORTER LAMBDA FUNCTION
 * =============================================================================
 * 
 * PURPOSE:
 * - Triggered by EventBridge on a schedule (daily by default)
 * - Generates statistics about task processing
 * - Sends summary report via SNS
 * 
 * FLOW:
 * EventBridge (cron) → Reporter Lambda → DynamoDB (read) → SNS (report)
 * 
 * KEY CONCEPT: Scheduled Lambda
 * - EventBridge can trigger Lambda on a cron schedule
 * - No external server or cron daemon needed
 * - Great for: backups, reports, cleanup, data aggregation
 * 
 * =============================================================================
 */

const { DynamoDBClient } = require('@aws-sdk/client-dynamodb');
const { DynamoDBDocumentClient, ScanCommand } = require('@aws-sdk/lib-dynamodb');
const { SNSClient, PublishCommand } = require('@aws-sdk/client-sns');

// Initialize AWS clients
const dynamoClient = new DynamoDBClient({});
const docClient = DynamoDBDocumentClient.from(dynamoClient);
const snsClient = new SNSClient({});

// Environment variables
const TABLE_NAME = process.env.DYNAMODB_TABLE;
const SNS_TOPIC_ARN = process.env.SNS_TOPIC_ARN;

/**
 * Get all tasks from the last 24 hours
 */
async function getRecentTasks() {
    const yesterday = new Date();
    yesterday.setDate(yesterday.getDate() - 1);
    const yesterdayISO = yesterday.toISOString();

    // Scan for recent tasks
    // In production, use GSI for better performance
    const result = await docClient.send(new ScanCommand({
        TableName: TABLE_NAME,
        FilterExpression: 'createdAt >= :yesterday',
        ExpressionAttributeValues: {
            ':yesterday': yesterdayISO
        }
    }));

    return result.Items || [];
}

/**
 * Generate statistics from tasks
 */
function generateStats(tasks) {
    const stats = {
        totalTasks: tasks.length,
        byStatus: {
            queued: 0,
            processing: 0,
            completed: 0,
            failed: 0
        },
        byPriority: {
            low: 0,
            medium: 0,
            high: 0,
            urgent: 0
        },
        processingTimes: [],
        averageProcessingTime: 0
    };

    for (const task of tasks) {
        // Count by status
        if (stats.byStatus.hasOwnProperty(task.status)) {
            stats.byStatus[task.status]++;
        }

        // Count by priority
        if (stats.byPriority.hasOwnProperty(task.priority)) {
            stats.byPriority[task.priority]++;
        }

        // Collect processing times
        if (task.processingResult && task.processingResult.processingTimeMs) {
            stats.processingTimes.push(task.processingResult.processingTimeMs);
        }
    }

    // Calculate average processing time
    if (stats.processingTimes.length > 0) {
        const sum = stats.processingTimes.reduce((a, b) => a + b, 0);
        stats.averageProcessingTime = Math.round(sum / stats.processingTimes.length);
    }

    // Clean up - don't include the array in the report
    delete stats.processingTimes;

    return stats;
}

/**
 * Format report as readable text
 */
function formatReport(stats, reportDate) {
    const report = `
═══════════════════════════════════════════════════════
     TASK QUEUE DAILY REPORT
     ${reportDate}
═══════════════════════════════════════════════════════

📊 SUMMARY
───────────────────────────────────────────────────────
   Total Tasks (24hr): ${stats.totalTasks}

📋 BY STATUS
───────────────────────────────────────────────────────
   ⏳ Queued:     ${stats.byStatus.queued}
   🔄 Processing: ${stats.byStatus.processing}
   ✅ Completed:  ${stats.byStatus.completed}
   ❌ Failed:     ${stats.byStatus.failed}

🎯 BY PRIORITY
───────────────────────────────────────────────────────
   🟢 Low:    ${stats.byPriority.low}
   🟡 Medium: ${stats.byPriority.medium}
   🟠 High:   ${stats.byPriority.high}
   🔴 Urgent: ${stats.byPriority.urgent}

⚡ PERFORMANCE
───────────────────────────────────────────────────────
   Average Processing Time: ${stats.averageProcessingTime}ms

═══════════════════════════════════════════════════════
              End of Report
═══════════════════════════════════════════════════════
`;

    return report;
}

/**
 * Send report via SNS
 */
async function sendReport(report, stats) {
    await snsClient.send(new PublishCommand({
        TopicArn: SNS_TOPIC_ARN,
        Subject: `📊 Task Queue Daily Report - ${new Date().toDateString()}`,
        Message: report,
        MessageAttributes: {
            'reportType': {
                DataType: 'String',
                StringValue: 'DAILY_REPORT'
            },
            'totalTasks': {
                DataType: 'Number',
                StringValue: stats.totalTasks.toString()
            }
        }
    }));
}

/**
 * Main Lambda handler
 */
exports.handler = async (event) => {
    console.log('Reporter Lambda invoked');
    console.log('Event:', JSON.stringify(event, null, 2));

    try {
        const reportDate = new Date().toISOString();

        // Get tasks from last 24 hours
        console.log('Fetching recent tasks...');
        const tasks = await getRecentTasks();
        console.log(`Found ${tasks.length} tasks in last 24 hours`);

        // Generate statistics
        const stats = generateStats(tasks);
        console.log('Generated stats:', JSON.stringify(stats, null, 2));

        // Format the report
        const report = formatReport(stats, reportDate);
        console.log('Report generated');

        // Send via SNS
        await sendReport(report, stats);
        console.log('Report sent via SNS');

        return {
            statusCode: 200,
            body: JSON.stringify({
                success: true,
                message: 'Daily report generated and sent',
                reportDate,
                stats
            })
        };

    } catch (error) {
        console.error('Error generating report:', error);

        return {
            statusCode: 500,
            body: JSON.stringify({
                success: false,
                error: 'Failed to generate report',
                details: error.message
            })
        };
    }
};
