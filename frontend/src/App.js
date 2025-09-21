import React, { useState, useEffect } from 'react';
import axios from 'axios';
import './App.css';

const API_BASE_URL = process.env.REACT_APP_API_URL || 'http://localhost:5000';

function App() {
  const [tasks, setTasks] = useState([]);
  const [newTask, setNewTask] = useState({ title: '', description: '' });
  const [editingTask, setEditingTask] = useState(null);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState('');
  const [apiInfo, setApiInfo] = useState(null);

  useEffect(() => {
    fetchTasks();
    fetchApiInfo();
  }, []);

  const fetchApiInfo = async () => {
    try {
      const response = await axios.get(`${API_BASE_URL}/api/info`);
      setApiInfo(response.data);
    } catch (err) {
      console.error('Failed to fetch API info:', err);
    }
  };

  const fetchTasks = async () => {
    try {
      setLoading(true);
      const response = await axios.get(`${API_BASE_URL}/api/tasks`);
      setTasks(response.data);
      setError('');
    } catch (err) {
      setError('Failed to fetch tasks. Make sure the backend is running.');
      console.error('Error fetching tasks:', err);
    } finally {
      setLoading(false);
    }
  };

  const createTask = async (e) => {
    e.preventDefault();
    if (!newTask.title.trim()) return;

    try {
      const response = await axios.post(`${API_BASE_URL}/api/tasks`, newTask);
      setTasks([response.data, ...tasks]);
      setNewTask({ title: '', description: '' });
      setError('');
    } catch (err) {
      setError('Failed to create task');
      console.error('Error creating task:', err);
    }
  };

  const updateTask = async (id, updates) => {
    try {
      const response = await axios.put(`${API_BASE_URL}/api/tasks/${id}`, updates);
      setTasks(tasks.map(task => task._id === id ? response.data : task));
      setEditingTask(null);
      setError('');
    } catch (err) {
      setError('Failed to update task');
      console.error('Error updating task:', err);
    }
  };

  const deleteTask = async (id) => {
    try {
      await axios.delete(`${API_BASE_URL}/api/tasks/${id}`);
      setTasks(tasks.filter(task => task._id !== id));
      setError('');
    } catch (err) {
      setError('Failed to delete task');
      console.error('Error deleting task:', err);
    }
  };

  const toggleComplete = async (task) => {
    await updateTask(task._id, { ...task, completed: !task.completed });
  };

  return (
    <div className="App">
      <header className="App-header">
        <h1>📋 Fullstack K8s Task Manager</h1>
        {apiInfo && (
          <div className="api-info">
            <p>Backend: {apiInfo.hostname} | Version: {apiInfo.version}</p>
          </div>
        )}
      </header>

      <main className="App-main">
        {error && <div className="error-message">{error}</div>}

        <section className="task-form-section">
          <h2>Add New Task</h2>
          <form onSubmit={createTask} className="task-form">
            <input
              type="text"
              placeholder="Task title..."
              value={newTask.title}
              onChange={(e) => setNewTask({ ...newTask, title: e.target.value })}
              required
            />
            <input
              type="text"
              placeholder="Task description (optional)..."
              value={newTask.description}
              onChange={(e) => setNewTask({ ...newTask, description: e.target.value })}
            />
            <button type="submit">Add Task</button>
          </form>
        </section>

        <section className="tasks-section">
          <h2>Tasks ({tasks.length})</h2>
          {loading ? (
            <div className="loading">Loading tasks...</div>
          ) : tasks.length === 0 ? (
            <div className="no-tasks">No tasks yet. Add one above!</div>
          ) : (
            <div className="tasks-list">
              {tasks.map(task => (
                <div key={task._id} className={`task-item ${task.completed ? 'completed' : ''}`}>
                  {editingTask === task._id ? (
                    <form 
                      onSubmit={(e) => {
                        e.preventDefault();
                        const formData = new FormData(e.target);
                        updateTask(task._id, {
                          title: formData.get('title'),
                          description: formData.get('description'),
                          completed: task.completed
                        });
                      }}
                      className="edit-form"
                    >
                      <input
                        name="title"
                        defaultValue={task.title}
                        required
                      />
                      <input
                        name="description"
                        defaultValue={task.description}
                      />
                      <div className="edit-actions">
                        <button type="submit">Save</button>
                        <button type="button" onClick={() => setEditingTask(null)}>Cancel</button>
                      </div>
                    </form>
                  ) : (
                    <>
                      <div className="task-content">
                        <h3>{task.title}</h3>
                        {task.description && <p>{task.description}</p>}
                        <small>Created: {new Date(task.createdAt).toLocaleDateString()}</small>
                      </div>
                      <div className="task-actions">
                        <button 
                          onClick={() => toggleComplete(task)}
                          className={`toggle-btn ${task.completed ? 'uncomplete' : 'complete'}`}
                        >
                          {task.completed ? '↶ Undo' : '✓ Complete'}
                        </button>
                        <button 
                          onClick={() => setEditingTask(task._id)}
                          className="edit-btn"
                        >
                          ✏️ Edit
                        </button>
                        <button 
                          onClick={() => deleteTask(task._id)}
                          className="delete-btn"
                        >
                          🗑️ Delete
                        </button>
                      </div>
                    </>
                  )}
                </div>
              ))}
            </div>
          )}
        </section>
      </main>

      <footer className="App-footer">
        <p>Running on Kubernetes 🚀</p>
      </footer>
    </div>
  );
}

export default App;