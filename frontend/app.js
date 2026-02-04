/**
 * =============================================================================
 * TASK QUEUE DASHBOARD - JAVASCRIPT APPLICATION
 * =============================================================================
 * 
 * This file handles all frontend interactions:
 * - Creating tasks via API
 * - Fetching and displaying tasks
 * - Real-time UI updates
 * - Toast notifications
 * 
 * =============================================================================
 */

// =============================================================================
// CONFIGURATION
// =============================================================================

// API Endpoint - UPDATE THIS AFTER TERRAFORM APPLY
// Run: terraform output api_endpoint
const API_ENDPOINT = 'YOUR_API_ENDPOINT_HERE';

// Auto-refresh interval (milliseconds)
const REFRESH_INTERVAL = 10000; // 10 seconds

// =============================================================================
// STATE
// =============================================================================

let tasks = [];
let currentFilter = 'all';
let refreshTimer = null;

// =============================================================================
// DOM ELEMENTS
// =============================================================================

const elements = {
    createTaskForm: document.getElementById('createTaskForm'),
    taskList: document.getElementById('taskList'),
    submitBtn: document.getElementById('submitBtn'),
    formMessage: document.getElementById('formMessage'),
    toastContainer: document.getElementById('toastContainer'),
    connectionStatus: document.getElementById('connectionStatus'),
    stats: {
        total: document.getElementById('statTotal'),
        queued: document.getElementById('statQueued'),
        processing: document.getElementById('statProcessing'),
        completed: document.getElementById('statCompleted')
    },
    filterBtns: document.querySelectorAll('.filter-btn')
};

// =============================================================================
// API FUNCTIONS
// =============================================================================

/**
 * Create a new task
 */
async function createTask(taskData) {
    const response = await fetch(`${API_ENDPOINT}/tasks`, {
        method: 'POST',
        headers: {
            'Content-Type': 'application/json'
        },
        body: JSON.stringify(taskData)
    });

    if (!response.ok) {
        const error = await response.json();
        throw new Error(error.error || 'Failed to create task');
    }

    return response.json();
}

/**
 * Fetch all tasks
 */
async function fetchTasks() {
    const response = await fetch(`${API_ENDPOINT}/tasks`);

    if (!response.ok) {
        throw new Error('Failed to fetch tasks');
    }

    return response.json();
}

/**
 * Fetch tasks by status
 */
async function fetchTasksByStatus(status) {
    const response = await fetch(`${API_ENDPOINT}/tasks?status=${status}`);

    if (!response.ok) {
        throw new Error('Failed to fetch tasks');
    }

    return response.json();
}

// =============================================================================
// UI FUNCTIONS
// =============================================================================

/**
 * Show a toast notification
 */
function showToast(message, type = 'info') {
    const toast = document.createElement('div');
    toast.className = `toast ${type}`;
    toast.innerHTML = `
        <span>${message}</span>
    `;

    elements.toastContainer.appendChild(toast);

    // Auto remove after 5 seconds
    setTimeout(() => {
        toast.classList.add('hiding');
        setTimeout(() => toast.remove(), 300);
    }, 5000);
}

/**
 * Show form message
 */
function showFormMessage(message, type) {
    elements.formMessage.textContent = message;
    elements.formMessage.className = `form-message ${type}`;

    // Auto hide after 5 seconds
    setTimeout(() => {
        elements.formMessage.className = 'form-message';
    }, 5000);
}

/**
 * Update statistics display
 */
function updateStats() {
    const stats = {
        total: tasks.length,
        queued: tasks.filter(t => t.status === 'queued').length,
        processing: tasks.filter(t => t.status === 'processing').length,
        completed: tasks.filter(t => t.status === 'completed').length
    };

    // Animate number changes
    animateNumber(elements.stats.total, stats.total);
    animateNumber(elements.stats.queued, stats.queued);
    animateNumber(elements.stats.processing, stats.processing);
    animateNumber(elements.stats.completed, stats.completed);
}

/**
 * Animate number change
 */
function animateNumber(element, targetValue) {
    const currentValue = parseInt(element.textContent) || 0;
    const diff = targetValue - currentValue;
    const duration = 500;
    const steps = 20;
    const stepValue = diff / steps;
    const stepDuration = duration / steps;

    let step = 0;
    const interval = setInterval(() => {
        step++;
        if (step >= steps) {
            element.textContent = targetValue;
            clearInterval(interval);
        } else {
            element.textContent = Math.round(currentValue + (stepValue * step));
        }
    }, stepDuration);
}

/**
 * Get priority badge HTML
 */
function getPriorityBadge(priority) {
    const badges = {
        low: '🟢',
        medium: '🟡',
        high: '🟠',
        urgent: '🔴'
    };
    return badges[priority] || '🟡';
}

/**
 * Format date for display
 */
function formatDate(dateString) {
    const date = new Date(dateString);
    const now = new Date();
    const diffMs = now - date;
    const diffMins = Math.floor(diffMs / 60000);
    const diffHours = Math.floor(diffMs / 3600000);
    const diffDays = Math.floor(diffMs / 86400000);

    if (diffMins < 1) return 'Just now';
    if (diffMins < 60) return `${diffMins}m ago`;
    if (diffHours < 24) return `${diffHours}h ago`;
    if (diffDays < 7) return `${diffDays}d ago`;

    return date.toLocaleDateString();
}

/**
 * Render a single task item
 */
function renderTaskItem(task) {
    return `
        <div class="task-item" data-task-id="${task.taskId}">
            <div class="task-header">
                <span class="task-title">${escapeHtml(task.title)}</span>
                <span class="task-status ${task.status}">${task.status}</span>
            </div>
            ${task.description ? `<p class="task-description">${escapeHtml(task.description)}</p>` : ''}
            <div class="task-meta">
                <span class="priority-badge">${getPriorityBadge(task.priority)} ${task.priority}</span>
                <span>📅 ${formatDate(task.createdAt)}</span>
                ${task.processingResult ? `<span>⚡ ${task.processingResult.processingTimeMs}ms</span>` : ''}
            </div>
        </div>
    `;
}

/**
 * Render the task list
 */
function renderTaskList() {
    const filteredTasks = currentFilter === 'all'
        ? tasks
        : tasks.filter(t => t.status === currentFilter);

    if (filteredTasks.length === 0) {
        elements.taskList.innerHTML = `
            <div class="empty-state">
                <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2">
                    <rect x="3" y="3" width="18" height="18" rx="2" ry="2"/>
                    <line x1="9" y1="9" x2="15" y2="9"/>
                    <line x1="9" y1="13" x2="15" y2="13"/>
                    <line x1="9" y1="17" x2="12" y2="17"/>
                </svg>
                <p>No tasks found</p>
                <p>Create your first task to get started!</p>
            </div>
        `;
        return;
    }

    elements.taskList.innerHTML = filteredTasks.map(renderTaskItem).join('');
}

/**
 * Update connection status UI
 */
function updateConnectionStatus(connected) {
    const statusDot = elements.connectionStatus.querySelector('.status-dot');
    const statusText = elements.connectionStatus.querySelector('.status-text');

    if (connected) {
        statusDot.classList.remove('error');
        statusText.textContent = 'Connected';
    } else {
        statusDot.classList.add('error');
        statusText.textContent = 'Disconnected';
    }
}

/**
 * Escape HTML to prevent XSS
 */
function escapeHtml(text) {
    const div = document.createElement('div');
    div.textContent = text;
    return div.innerHTML;
}

// =============================================================================
// DATA FUNCTIONS
// =============================================================================

/**
 * Load tasks from API
 */
async function loadTasks() {
    try {
        const result = await fetchTasks();
        tasks = result.tasks || [];
        updateStats();
        renderTaskList();
        updateConnectionStatus(true);
    } catch (error) {
        console.error('Error loading tasks:', error);
        updateConnectionStatus(false);

        // Show demo data if API not configured
        if (API_ENDPOINT === 'YOUR_API_ENDPOINT_HERE') {
            showDemoMode();
        }
    }
}

/**
 * Refresh tasks
 */
async function refreshTasks() {
    const refreshBtn = document.querySelector('.btn-secondary');
    refreshBtn.classList.add('loading');

    await loadTasks();

    setTimeout(() => {
        refreshBtn.classList.remove('loading');
    }, 500);
}

/**
 * Show demo mode when API is not configured
 */
function showDemoMode() {
    showToast('Demo Mode: Update API_ENDPOINT in app.js after terraform apply', 'info');

    // Add some demo tasks
    tasks = [
        {
            taskId: 'demo-1',
            title: 'Process Customer Order #12345',
            description: 'Validate payment and update inventory for order.',
            priority: 'high',
            status: 'completed',
            createdAt: new Date(Date.now() - 3600000).toISOString(),
            processingResult: { processingTimeMs: 1523 }
        },
        {
            taskId: 'demo-2',
            title: 'Send Welcome Email',
            description: 'Send onboarding email to new user.',
            priority: 'medium',
            status: 'processing',
            createdAt: new Date(Date.now() - 60000).toISOString()
        },
        {
            taskId: 'demo-3',
            title: 'Generate Monthly Report',
            description: 'Aggregate sales data for monthly report.',
            priority: 'low',
            status: 'queued',
            createdAt: new Date().toISOString()
        }
    ];

    updateStats();
    renderTaskList();
}

// =============================================================================
// EVENT HANDLERS
// =============================================================================

/**
 * Handle form submission
 */
async function handleFormSubmit(event) {
    event.preventDefault();

    const formData = new FormData(event.target);
    const taskData = {
        title: formData.get('title'),
        description: formData.get('description'),
        priority: formData.get('priority')
    };

    // Validate
    if (!taskData.title.trim()) {
        showFormMessage('Please enter a task title', 'error');
        return;
    }

    // Show loading state
    elements.submitBtn.classList.add('loading');
    elements.submitBtn.disabled = true;

    try {
        // Check if API is configured
        if (API_ENDPOINT === 'YOUR_API_ENDPOINT_HERE') {
            // Demo mode - add task locally
            const demoTask = {
                taskId: `demo-${Date.now()}`,
                ...taskData,
                status: 'queued',
                createdAt: new Date().toISOString()
            };
            tasks.unshift(demoTask);
            updateStats();
            renderTaskList();
            showFormMessage('Task created (Demo Mode)', 'success');
            showToast('Task created successfully!', 'success');
        } else {
            // Real API call
            await createTask(taskData);
            showFormMessage('Task created and queued for processing!', 'success');
            showToast('Task created successfully!', 'success');

            // Refresh task list
            await loadTasks();
        }

        // Reset form
        event.target.reset();

    } catch (error) {
        console.error('Error creating task:', error);
        showFormMessage(error.message, 'error');
        showToast('Failed to create task', 'error');
    } finally {
        elements.submitBtn.classList.remove('loading');
        elements.submitBtn.disabled = false;
    }
}

/**
 * Handle filter button click
 */
function handleFilterClick(event) {
    const filter = event.target.dataset.filter;
    if (!filter) return;

    currentFilter = filter;

    // Update active state
    elements.filterBtns.forEach(btn => {
        btn.classList.toggle('active', btn.dataset.filter === filter);
    });

    renderTaskList();
}

// =============================================================================
// INITIALIZATION
// =============================================================================

/**
 * Initialize the application
 */
function init() {
    // Attach event listeners
    elements.createTaskForm.addEventListener('submit', handleFormSubmit);
    elements.filterBtns.forEach(btn => {
        btn.addEventListener('click', handleFilterClick);
    });

    // Load initial data
    loadTasks();

    // Set up auto-refresh
    refreshTimer = setInterval(loadTasks, REFRESH_INTERVAL);

    console.log('Task Queue Dashboard initialized');
    console.log('API Endpoint:', API_ENDPOINT);

    if (API_ENDPOINT === 'YOUR_API_ENDPOINT_HERE') {
        console.warn('⚠️ API endpoint not configured. Running in demo mode.');
        console.warn('Run "terraform output api_endpoint" and update the API_ENDPOINT constant.');
    }
}

// Start the application when DOM is ready
document.addEventListener('DOMContentLoaded', init);

// Cleanup on page unload
window.addEventListener('beforeunload', () => {
    if (refreshTimer) {
        clearInterval(refreshTimer);
    }
});
