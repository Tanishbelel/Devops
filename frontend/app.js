// ── API URL ─────────────────────────────────────────────────────────────────
const API_URL = (window.location.hostname === 'localhost' || window.location.hostname === '127.0.0.1')
    ? 'http://localhost:5001'
    : window.location.protocol + '//' + window.location.host;

// ── State ───────────────────────────────────────────────────────────────────
let authToken = null;
let currentUser = null;
let faculties = [];
let filteredFaculties = [];
let selectedRating = 0;

// ── Bootstrap ────────────────────────────────────────────────────────────────
window.addEventListener('load', () => {
    // Check if user is already logged in
    authToken = localStorage.getItem('authToken');
    const userEmail = localStorage.getItem('userEmail');
    const isAdmin = localStorage.getItem('isAdmin') === 'true';
    
    if (authToken && userEmail) {
        currentUser = { email: userEmail, isAdmin: isAdmin };
    }
    
    updateUIBasedOnAuth();
    loadFaculties();
    setupEventListeners();
});

// ── Auth UI ──────────────────────────────────────────────────────────────────
function updateUIBasedOnAuth() {
    const authSection  = document.getElementById('authSection');
    const mainSection  = document.getElementById('mainSection');
    const adminLink    = document.getElementById('adminLink');
    const userDisplay  = document.getElementById('userDisplay');

    if (currentUser && authToken) {
        authSection.style.display  = 'none';
        mainSection.style.display  = 'block';
        userDisplay.textContent    = currentUser.email;
        // Show admin link only for admin users
        adminLink.style.display    = currentUser.isAdmin ? 'block' : 'none';
    } else {
        authSection.style.display  = 'flex';
        mainSection.style.display  = 'none';
        userDisplay.textContent    = '';
    }
}

// ── Tab switching (Login / Sign Up) ──────────────────────────────────────────
function switchAuthTab(tab) {
    // Tabs
    document.getElementById('loginTab').classList.remove('active');
    document.getElementById('signupTab').classList.remove('active');
    document.getElementById(tab + 'Tab').classList.add('active');

    // Buttons
    document.getElementById('loginTabBtn').classList.remove('active');
    document.getElementById('signupTabBtn').classList.remove('active');
    document.getElementById(tab + 'TabBtn').classList.add('active');

    // Clear messages
    document.getElementById('loginMessage').className  = 'message';
    document.getElementById('signupMessage').className = 'message';
}

// ── Email / Password Login ───────────────────────────────────────────────────
async function handleLogin(event) {
    event.preventDefault();

    const email    = document.getElementById('loginEmail').value.trim();
    const password = document.getElementById('loginPassword').value;
    const msgEl    = document.getElementById('loginMessage');

    setMessage(msgEl, '', '');

    try {
        const response = await fetch(`${API_URL}/api/auth/login`, {
            method: 'POST',
            headers: { 'Content-Type': 'application/json' },
            body: JSON.stringify({ email, password })
        });

        const data = await response.json();

        if (!response.ok) {
            throw new Error(data.message || 'Login failed');
        }

        // Store auth info
        authToken = data.token;
        currentUser = {
            email: data.user.email,
            isAdmin: data.user.is_admin
        };

        localStorage.setItem('authToken', authToken);
        localStorage.setItem('userEmail', currentUser.email);
        localStorage.setItem('isAdmin', currentUser.isAdmin);

        setMessage(msgEl, '✅ Login successful!', 'success');
        setTimeout(() => {
            updateUIBasedOnAuth();
            loadFaculties();
        }, 500);
    } catch (err) {
        setMessage(msgEl, '❌ ' + (err.message || 'Login failed'), 'error');
        console.error('Login error:', err);
    }
}

// ── Email / Password Sign Up ─────────────────────────────────────────────────
async function handleSignup(event) {
    event.preventDefault();

    const email    = document.getElementById('signupEmail').value.trim();
    const password = document.getElementById('signupPassword').value;
    const msgEl    = document.getElementById('signupMessage');

    setMessage(msgEl, '', '');

    try {
        const response = await fetch(`${API_URL}/api/auth/register`, {
            method: 'POST',
            headers: { 'Content-Type': 'application/json' },
            body: JSON.stringify({ email, password })
        });

        const data = await response.json();

        if (!response.ok) {
            throw new Error(data.message || 'Registration failed');
        }

        setMessage(msgEl, '✅ Account created! Please login.', 'success');
        setTimeout(() => {
            document.getElementById('signupEmail').value = '';
            document.getElementById('signupPassword').value = '';
            switchAuthTab('login');
        }, 1000);
    } catch (err) {
        setMessage(msgEl, '❌ ' + (err.message || 'Registration failed'), 'error');
        console.error('Signup error:', err);
    }
}

// ── Logout ────────────────────────────────────────────────────────────────────
async function logout() {
    try {
        if (authToken) {
            await fetch(`${API_URL}/api/auth/logout`, {
                method: 'POST',
                headers: { 'Authorization': `Bearer ${authToken}` }
            });
        }
    } catch (err) {
        console.error('Logout error:', err);
    } finally {
        // Clear auth info
        authToken = null;
        currentUser = null;
        localStorage.removeItem('authToken');
        localStorage.removeItem('userEmail');
        localStorage.removeItem('isAdmin');
        updateUIBasedOnAuth();
    }
}

// ── Faculties — Student View ──────────────────────────────────────────────────
async function loadFaculties() {
    const container = document.getElementById('facultiesList');
    if (container) {
        container.innerHTML = '<div class="loading"><div class="spinner"></div><span>Loading…</span></div>';
    }

    try {
        const response = await fetch(`${API_URL}/api/faculties`);
        const data = await response.json();
        faculties = data.faculties || [];
        filteredFaculties = [...faculties];
        renderFaculties();
    } catch (err) {
        console.error('Error loading faculties:', err);
        if (container) {
            container.innerHTML = '<p style="color:#9ca3af;padding:2rem 0;">Could not load faculties. Is the backend running?</p>';
        }
    }
}

function filterFaculties() {
    const yearFilter    = document.getElementById('yearFilter').value;
    const subjectFilter = document.getElementById('subjectFilter').value.toLowerCase().trim();

    filteredFaculties = faculties.filter(fac => {
        const yearMatch    = !yearFilter    || fac.year === yearFilter;
        const subjectMatch = !subjectFilter || (fac.subject || '').toLowerCase().includes(subjectFilter);
        return yearMatch && subjectMatch;
    });

    renderFaculties();
}

function renderFaculties() {
    const container = document.getElementById('facultiesList');
    if (!container) return;

    if (filteredFaculties.length === 0) {
        container.innerHTML = '<p style="color:#9ca3af;padding:2rem 0;">No faculties found.</p>';
        return;
    }

    container.innerHTML = filteredFaculties.map(fac => `
        <div class="faculty-card" onclick="openFacultyModal('${fac.id}')">
            ${fac.photo ? `<img src="${fac.photo}" style="width: 100%; height: 200px; object-fit: cover; border-radius: 0.25rem 0.25rem 0 0;">` : '<div style="width: 100%; height: 200px; background: linear-gradient(135deg, #667eea 0%, #764ba2 100%); display: flex; align-items: center; justify-content: center; color: white; font-size: 1rem;">No Photo</div>'}
            <div style="padding: 1rem;">
                <div class="faculty-name">${escHtml(fac.name)}</div>
                <div class="faculty-subject">${escHtml(fac.subject)}</div>
                <span class="faculty-year">${escHtml(fac.year)}</span>
                <div class="faculty-tagline">"${escHtml(fac.tagline)}"</div>
                <div class="faculty-rating">
                    <span class="rating-stars">${renderStars(fac.average_rating)}</span>
                    <span>${fac.average_rating ? Number(fac.average_rating).toFixed(1) : 'N/A'}</span>
                    <span class="rating-count">(${fac.total_ratings || 0} reviews)</span>
                </div>
            </div>
        </div>
    `).join('');
}

function renderStars(rating) {
    let stars = '';
    const r = Math.round(rating) || 0;
    for (let i = 1; i <= 5; i++) {
        stars += i <= r ? '★' : '☆';
    }
    return stars;
}

// ── Faculty Detail Modal ──────────────────────────────────────────────────────
async function openFacultyModal(facultyId) {
    const faculty = faculties.find(f => f.id === facultyId);
    if (!faculty) return;

    try {
        // Fetch ratings/comments for this faculty
        const response = await fetch(`${API_URL}/api/faculties/${facultyId}/ratings`);
        const ratingsData = await response.json();
        const ratings = ratingsData.ratings || [];

        const modal     = document.getElementById('facultyModal');
        const detailDiv = document.getElementById('facultyDetail');

        let ratingForm;
        if (authToken && currentUser) {
            ratingForm = `
                <div class="rating-section">
                    <h3>Share Your Review</h3>
                    <div class="rating-input">
                        <span>Rating:</span>
                        <div class="stars" id="starRating">
                            <span class="star" onclick="setRating(1)">★</span>
                            <span class="star" onclick="setRating(2)">★</span>
                            <span class="star" onclick="setRating(3)">★</span>
                            <span class="star" onclick="setRating(4)">★</span>
                            <span class="star" onclick="setRating(5)">★</span>
                        </div>
                    </div>
                    <div class="comment-input">
                        <textarea id="commentText" placeholder="Share your thoughts…"></textarea>
                        <button onclick="submitReview('${facultyId}')" class="btn-primary">Submit Review</button>
                    </div>
                </div>`;
        } else {
            ratingForm = '<p style="color:#9ca3af;font-size:.9rem;">Please login to leave a review.</p>';
        }

        const commentsHTML = ratings.length > 0 ? ratings.map(r => `
            <div class="comment">
                <div class="comment-text">${escHtml(r.comment || r.rating)}</div>
                <div class="comment-meta">Anonymous • ${new Date(r.timestamp).toLocaleDateString()}</div>
            </div>
        `).join('') : '<p style="color:#9ca3af;font-size:.9rem;">No reviews yet.</p>';

        detailDiv.innerHTML = `
            <div class="faculty-detail">
                ${faculty.photo ? `<img src="${faculty.photo}" style="width: 100%; max-height: 400px; object-fit: cover; border-radius: 0.25rem; margin-bottom: 1rem;">` : ''}
                <div class="detail-header">
                    <div class="detail-name">${escHtml(faculty.name)}</div>
                    <div class="detail-info">${escHtml(faculty.subject)} · ${escHtml(faculty.year)}</div>
                    <div class="detail-info">"${escHtml(faculty.tagline)}"</div>
                    <div class="detail-info">⭐ ${faculty.average_rating ? Number(faculty.average_rating).toFixed(1) : 'N/A'} (${faculty.total_ratings || 0} ratings)</div>
                </div>
                ${ratingForm}
                <div class="comments-section">
                    <h3>Reviews</h3>
                    ${commentsHTML}
                </div>
            </div>`;

        selectedRating = 0;
        updateStarDisplay();
        modal.style.display = 'flex';
    } catch (err) {
        console.error('Error loading faculty details:', err);
        alert('Failed to load faculty details');
    }
}

function setRating(rating) {
    selectedRating = rating;
    updateStarDisplay();
}

function updateStarDisplay() {
    document.querySelectorAll('#starRating .star').forEach((star, i) => {
        star.classList.toggle('active', i < selectedRating);
    });
}

function closeFacultyModal() {
    document.getElementById('facultyModal').style.display = 'none';
}

async function submitReview(facultyId) {
    if (!authToken || !currentUser) { alert('Please login to submit a review.'); return; }
    if (selectedRating === 0) { alert('Please select a rating.'); return; }

    const commentText = (document.getElementById('commentText').value || '').trim();

    try {
        const res = await fetch(`${API_URL}/api/faculties/${facultyId}/rate`, {
            method: 'POST',
            headers: { 
                'Content-Type': 'application/json', 
                'Authorization': `Bearer ${authToken}` 
            },
            body: JSON.stringify({ rating: selectedRating, comment: commentText })
        });

        if (!res.ok) throw new Error('Failed to submit rating');

        if (commentText) {
            const cRes = await fetch(`${API_URL}/api/faculties/${facultyId}/comments`, {
                method: 'POST',
                headers: { 
                    'Content-Type': 'application/json', 
                    'Authorization': `Bearer ${authToken}` 
                },
                body: JSON.stringify({ text: commentText })
            });
            if (!cRes.ok) throw new Error('Failed to submit comment');
        }

        alert('Review submitted successfully!');
        await loadFaculties();
        closeFacultyModal();
    } catch (err) {
        console.error('Error submitting review:', err);
        alert('Failed to submit review: ' + err.message);
    }
}

// ── Section & Admin Tab helpers ───────────────────────────────────────────────
function showSection(sectionId) {
    document.querySelectorAll('.section').forEach(s => {
        s.classList.remove('active');
        s.style.display = 'none';
    });
    const target = document.getElementById(sectionId);
    if (target) {
        target.classList.add('active');
        target.style.display = 'block';
    }
}

function showAdminTab(tabName, evt) {
    // Hide all tab content
    document.querySelectorAll('.tab-content').forEach(t => {
        t.style.display = 'none';
        t.classList.remove('active');
    });
    // Remove active from all admin tab buttons
    document.querySelectorAll('.admin-tabs .tab-btn').forEach(b => b.classList.remove('active'));

    const tab = document.getElementById(tabName + 'Tab');
    if (tab) { tab.style.display = 'block'; tab.classList.add('active'); }

    if (evt && evt.target) evt.target.classList.add('active');
}

// ── Admin — Import ────────────────────────────────────────────────────────────
async function importFaculties() {
    if (!authToken || !currentUser || !currentUser.isAdmin) { 
        alert('Admin access required.'); 
        return; 
    }

    const jsonInput = document.getElementById('jsonInput').value;
    const msgEl     = document.getElementById('importMessage');

    try {
        const parsed = JSON.parse(jsonInput);

        const res = await fetch(`${API_URL}/api/admin/faculties/bulk`, {
            method: 'POST',
            headers: { 
                'Content-Type': 'application/json', 
                'Authorization': `Bearer ${authToken}` 
            },
            body: JSON.stringify({ faculties: parsed })
        });

        const data = await res.json();

        if (res.ok) {
            setMessage(msgEl, `✅ Successfully imported ${data.imported} faculties.`, 'success');
            document.getElementById('jsonInput').value = '';
            setTimeout(loadFaculties, 1500);
        } else {
            throw new Error(data.message || 'Import failed');
        }
    } catch (err) {
        setMessage(msgEl, '❌ ' + err.message, 'error');
    }
}

// ── Admin — Add Faculty ───────────────────────────────────────────────────────
async function addNewFaculty(event) {
    event.preventDefault();
    if (!authToken || !currentUser || !currentUser.isAdmin) { 
        alert('Admin access required.'); 
        return; 
    }

    const faculty = {
        name:    document.getElementById('facName').value.trim(),
        subject: document.getElementById('facSubject').value.trim(),
        year:    document.getElementById('facYear').value,
        tagline: document.getElementById('facTagline').value.trim()
    };
    
    // Handle photo upload
    const photoFile = document.getElementById('facPhoto').files[0];
    if (photoFile) {
        try {
            const photoBase64 = await fileToBase64(photoFile);
            faculty.photo = photoBase64;
        } catch (err) {
            alert('Error reading photo file');
            return;
        }
    }
    
    const msgEl = document.getElementById('addMessage');

    try {
        const res = await fetch(`${API_URL}/api/admin/faculties`, {
            method: 'POST',
            headers: { 
                'Content-Type': 'application/json', 
                'Authorization': `Bearer ${authToken}` 
            },
            body: JSON.stringify(faculty)
        });

        const data = await res.json();

        if (res.ok) {
            setMessage(msgEl, '✅ Faculty added successfully!', 'success');
            event.target.reset();
            document.getElementById('photoPreview').innerHTML = '';
            setTimeout(loadFaculties, 1500);
        } else {
            throw new Error(data.message || 'Add failed');
        }
    } catch (err) {
        setMessage(msgEl, '❌ ' + err.message, 'error');
    }
}

// ── Event Listeners ───────────────────────────────────────────────────────────
function setupEventListeners() {
    // Close modal on backdrop click
    document.addEventListener('click', e => {
        const modal = document.getElementById('facultyModal');
        if (e.target === modal) closeFacultyModal();
    });

    // Close modal on Escape
    document.addEventListener('keydown', e => {
        if (e.key === 'Escape') closeFacultyModal();
    });

    // Photo preview on file select
    const photoInput = document.getElementById('facPhoto');
    if (photoInput) {
        photoInput.addEventListener('change', (e) => {
            const file = e.target.files[0];
            if (file) {
                const reader = new FileReader();
                reader.onload = (event) => {
                    const preview = document.getElementById('photoPreview');
                    preview.innerHTML = `<img src="${event.target.result}" style="width: 100%; height: auto; border-radius: 0.25rem;">`;
                };
                reader.readAsDataURL(file);
            }
        });
    }
}

// ── Utilities ─────────────────────────────────────────────────────────────────
function setMessage(el, text, type) {
    if (!el) return;
    el.textContent = text;
    el.className   = 'message' + (type ? ' ' + type + ' show' : '');
}

function fileToBase64(file) {
    return new Promise((resolve, reject) => {
        const reader = new FileReader();
        reader.onload = () => resolve(reader.result);
        reader.onerror = reject;
        reader.readAsDataURL(file);
    });
}

function escHtml(str) {
    if (!str) return '';
    return String(str)
        .replace(/&/g, '&amp;')
        .replace(/</g, '&lt;')
        .replace(/>/g, '&gt;')
        .replace(/"/g, '&quot;');
}
