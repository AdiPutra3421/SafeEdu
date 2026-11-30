@extends('layouts.admin')

@section('title', 'Pesan Konfirmasi Teknisi')

@section('content')
<header class="topbar">
  <div class="page-title">
    <h2>Pesan Konfirmasi Teknisi</h2>
    <p>Daftar laporan tindak lanjut, progres penanganan, dan konfirmasi penyelesaian dari tim teknisi (lapangan dan konseling).</p>
  </div>
  <div class="topbar-actions">
    <button class="btn btn-outline btn-sm" onclick="reloadConfirmations()">
      <svg width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2">
        <path d="M23 4v6h-6"/>
        <path d="M20.49 15a9 9 0 1 1-2.12-9.36L23 10"/>
      </svg>
      Segarkan Pesan
    </button>
  </div>
</header>

<main class="content-body">
  <!-- Quick Summary Bar -->
  <div style="display: flex; gap: 16px; margin-bottom: 24px; flex-wrap: wrap;">
    <div style="background: white; border: 1px solid var(--border-color); border-radius: var(--radius-md); padding: 12px 20px; flex: 1; min-width: 200px; box-shadow: var(--shadow-sm);">
      <div style="font-size: 0.76rem; color: var(--text-muted); font-weight: 600; text-transform: uppercase;">Total Konfirmasi Masuk</div>
      <div style="font-size: 1.5rem; font-weight: 700; color: var(--text-main); margin-top: 2px;" id="count-total-conf">0</div>
    </div>
    <div style="background: white; border: 1px solid var(--border-color); border-radius: var(--radius-md); padding: 12px 20px; flex: 1; min-width: 200px; box-shadow: var(--shadow-sm);">
      <div style="font-size: 0.76rem; color: var(--text-muted); font-weight: 600; text-transform: uppercase;">Dalam Pengerjaan</div>
      <div style="font-size: 1.5rem; font-weight: 700; color: var(--status-process-text); margin-top: 2px;" id="count-in-progress">0</div>
    </div>
    <div style="background: white; border: 1px solid var(--border-color); border-radius: var(--radius-md); padding: 12px 20px; flex: 1; min-width: 200px; box-shadow: var(--shadow-sm);">
      <div style="font-size: 0.76rem; color: var(--text-muted); font-weight: 600; text-transform: uppercase;">Pekerjaan Selesai</div>
      <div style="font-size: 1.5rem; font-weight: 700; color: var(--status-success-text); margin-top: 2px;" id="count-finished">0</div>
    </div>
  </div>

  <!-- Type & Status Toolbar -->
  <div class="toolbar-container" style="flex-wrap: wrap; gap: 12px; margin-bottom: 12px;">
    <!-- Filter Tabs for Report Types -->
    <div class="filter-group">
      <button class="filter-btn active" data-type="all" onclick="setConfTypeFilter('all', this)">Semua Jenis (<span id="count-type-all">0</span>)</button>
      <button class="filter-btn" data-type="fasilitas" onclick="setConfTypeFilter('fasilitas', this)">
        <svg width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" style="vertical-align: -2px; margin-right: 4px;">
          <rect x="2" y="3" width="20" height="14" rx="2"/>
        </svg>
        Fasilitas (<span id="count-type-fasilitas">0</span>)
      </button>
      <button class="filter-btn" data-type="kode_etik" onclick="setConfTypeFilter('kode_etik', this)">
        <svg width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" style="vertical-align: -2px; margin-right: 4px;">
          <path d="M12 22s8-4 8-10V5l-8-3-8 3v7c0 6 8 10 8 10z"/>
        </svg>
        Kode Etik (<span id="count-type-ethics">0</span>)
      </button>
    </div>

    <div style="font-size: 0.82rem; color: var(--text-muted); margin-left: auto;">
      Menampilkan komunikasi sinkronisasi dua arah antara Admin dan Teknisi
    </div>
  </div>

  <!-- Status Filter Sub-nav -->
  <div class="toolbar-container" style="margin-bottom: 20px;">
    <div class="filter-group">
      <button class="filter-btn active" onclick="setConfFilter('all', this)">Semua Status</button>
      <button class="filter-btn" onclick="setConfFilter('in_progress', this)">Sedang Dikerjakan</button>
      <button class="filter-btn" onclick="setConfFilter('completed', this)">Pekerjaan Selesai</button>
      <button class="filter-btn" onclick="setConfFilter('rejected', this)">Ditolak</button>
      <button class="filter-btn" onclick="setConfFilter('unverified', this)">Perlu Approval Admin</button>
      <button class="filter-btn" onclick="setConfFilter('unconfirmed', this)">Belum Dikonfirmasi</button>
    </div>
  </div>

  <!-- Confirmation Cards Grid -->
  <div class="confirmation-grid" id="confirmationList">
    <!-- Rendered dynamically -->
  </div>
</main>

<div class="modal-overlay" id="confirmationDetailModal" onclick="closeConfirmationDetail(event)">
  <div class="modal-dialog" style="max-width:720px;">
    <div class="modal-header">
      <div>
        <h3 id="confirmation-detail-title">Detail Konfirmasi Teknisi</h3>
        <p style="font-size:.78rem;color:var(--text-muted);margin-top:2px;">Tinjau laporan dan bukti pekerjaan sebelum memvalidasi.</p>
      </div>
      <button type="button" class="close-btn" aria-label="Tutup detail konfirmasi" onclick="closeConfirmationDetail()">&times;</button>
    </div>
    <div class="modal-body" id="confirmation-detail-body" style="max-height:65vh;overflow:auto;"></div>
    <div class="modal-footer" id="confirmation-detail-actions"></div>
  </div>
</div>

<div class="modal-overlay" id="confirmationImageModal" onclick="closeConfirmationImage(event)">
  <div class="modal-dialog" style="width:min(900px,90vw);">
    <div class="modal-header">
      <h3 id="confirmation-image-title">Pratinjau Foto</h3>
      <button type="button" class="close-btn" aria-label="Tutup pratinjau foto" onclick="closeConfirmationImage()">&times;</button>
    </div>
    <div class="modal-body" style="text-align:center;">
      <img id="confirmation-image-large" src="" alt="" style="max-width:100%;max-height:75vh;object-fit:contain;border-radius:8px;">
    </div>
  </div>
</div>

<!-- Toast Notification -->
<div class="toast-container" id="toastContainer"></div>
@endsection

@section('scripts')
<script>
  let currentConfFilter = 'all';
  let currentConfTypeFilter = 'all';
  let confData = [];
  let selectedConfirmationId = null;

  function escapeHtml(value) {
    return String(value ?? '').replace(/[&<>"']/g, character => ({
      '&': '&amp;',
      '<': '&lt;',
      '>': '&gt;',
      '"': '&quot;',
      "'": '&#39;'
    })[character]);
  }

  function proofUrl(path) {
    if (typeof path !== 'string') return null;
    const segments = path.split('/');
    if (segments.length === 0 || segments.some(segment =>
      !segment || segment === '.' || segment === '..' || segment.includes('\\')
    )) {
      return null;
    }
    return `/api/gambar/${segments.map(encodeURIComponent).join('/')}`;
  }

  function openConfirmationImage(url, title) {
    document.getElementById('confirmation-image-title').textContent = title || 'Pratinjau Foto';
    const image = document.getElementById('confirmation-image-large');
    image.src = url;
    image.alt = title || 'Foto bukti';
    document.getElementById('confirmationImageModal').classList.add('active');
  }

  function closeConfirmationImage(event) {
    if (event && event.target !== event.currentTarget) return;
    document.getElementById('confirmationImageModal').classList.remove('active');
    document.getElementById('confirmation-image-large').src = '';
  }

  function getLatestProofLog(item) {
    const logs = item.log_pengerjaans || [];
    return logs
      .filter(log => typeof log.photo_proof === 'string' && log.photo_proof)
      .sort((left, right) => {
        const dateDifference =
          Date.parse(right.created_at || '') - Date.parse(left.created_at || '');
        return Number.isNaN(dateDifference) || dateDifference === 0
          ? Number(right.id || 0) - Number(left.id || 0)
          : dateDifference;
      })[0] || null;
  }

  function openConfirmationDetail(confId) {
    const item = confData.find(conf => Number(conf.id) === Number(confId));
    if (!item) return;
    selectedConfirmationId = Number(item.id);

    const logs = item.log_pengerjaans || [];
    const latestLog = logs.length ? logs[logs.length - 1] : null;
    const latestProof = getLatestProofLog(item);
    const completionImage = latestProof ? proofUrl(latestProof.photo_proof) : null;
    const note = latestLog?.catatan_teknisi || item.catatan_admin || 'Belum ada catatan.';
    const photoMarkup = completionImage
      ? `<button type="button" class="confirmation-preview-button" data-preview-url="${escapeHtml(completionImage)}" data-preview-title="Foto bukti penyelesaian teknisi" style="padding:0;border:0;background:none;text-align:left;cursor:zoom-in;">
            <span style="display:block;font-size:.78rem;font-weight:600;margin-bottom:6px;">Foto bukti penyelesaian teknisi</span>
            <img src="${escapeHtml(completionImage)}" alt="Foto bukti pekerjaan teknisi" style="width:160px;height:120px;object-fit:cover;border-radius:8px;">
          </button>`
      : '<span style="font-size:.8rem;color:var(--text-muted);">Belum ada foto bukti penyelesaian teknisi.</span>';

    const isEthics = item.pengaduan?.kategori?.jenis && item.pengaduan?.kategori?.jenis !== 'fasilitas';
    const typeLabel = isEthics ? 'Kode Etik' : 'Fasilitas';
    const techName = item.teknisi?.nama || (item.teknisi_id == 2 ? 'Bambang Teknisi' : 'Petugas / Teknisi');
    const isCounseling = ['konseling', 'etik'].includes(item.teknisi?.bidang) || item.teknisi?.role === 'guru_bk' || isEthics;
    const divisionName = isCounseling ? 'Bimbingan Konseling (Kode Etik)' : 'Divisi Sarpras (Lapangan)';

    document.getElementById('confirmation-detail-title').textContent =
      `Tugas-${item.id} · RPT-${item.pengaduan_id} (${typeLabel})`;
    document.getElementById('confirmation-detail-body').innerHTML = `
      <div style="background:var(--bg-subtle);padding:16px;border-radius:var(--radius-md);">
        <div style="display:flex;justify-content:space-between;align-items:center;margin-bottom:8px;">
          <span style="font-size:0.78rem;font-weight:700;color:var(--text-muted);">Petugas: <strong style="color:var(--text-main);">${escapeHtml(techName)}</strong> (${divisionName})</span>
          <span class="badge ${isEthics ? 'badge-ethics' : 'badge-facility'}">${typeLabel}</span>
        </div>
        <h4 style="font-size:1rem;margin-bottom:6px;">${escapeHtml(item.pengaduan?.judul || '-')}</h4>
        <div style="font-size:.82rem;color:var(--text-muted);margin-bottom:10px;">${escapeHtml(item.pengaduan?.lokasi_kejadian || '-')}</div>
        <p style="font-size:.84rem;white-space:pre-wrap;">${escapeHtml(item.pengaduan?.deskripsi || 'Tidak ada deskripsi.')}</p>
        <div style="border-top:1px solid var(--border-color);margin-top:12px;padding-top:12px;">
          <strong style="font-size:.78rem;">Catatan Petugas / Teknisi:</strong>
          <p style="font-size:.84rem;white-space:pre-wrap;margin-top:4px;">${escapeHtml(note)}</p>
        </div>
        <div style="display:flex;flex-wrap:wrap;gap:14px;margin-top:14px;">${photoMarkup}</div>
      </div>
    `;

    const body = document.getElementById('confirmation-detail-body');
    body.querySelectorAll('.confirmation-preview-button').forEach(button => {
      button.addEventListener('click', () => openConfirmationImage(
        button.dataset.previewUrl,
        button.dataset.previewTitle
      ));
    });

    const actions = document.getElementById('confirmation-detail-actions');
    if (item.status === 'menunggu_konfirmasi') {
      actions.innerHTML = `
        <button type="button" class="btn btn-outline" onclick="closeConfirmationDetail()">Tutup</button>
        <div style="display:flex;gap:8px;flex-wrap:wrap;">
          <button type="button" class="btn btn-outline" style="color:#b91c1c;border-color:#fca5a5;" onclick="showCompletionRejectForm()">Tolak Bukti</button>
          <button type="button" class="btn btn-primary" onclick="handleApprove(${Number(item.id)})">Validasi & Tutup</button>
        </div>
      `;
    } else {
      actions.innerHTML = '<button type="button" class="btn btn-primary" onclick="closeConfirmationDetail()">Tutup</button>';
    }
    document.getElementById('confirmationDetailModal').classList.add('active');
  }

  function closeConfirmationDetail(event) {
    if (event && event.target !== event.currentTarget) return;
    document.getElementById('confirmationDetailModal').classList.remove('active');
    selectedConfirmationId = null;
  }

  function showCompletionRejectForm() {
    const actions = document.getElementById('confirmation-detail-actions');
    actions.innerHTML = `
      <div style="width:100%;">
        <label class="form-label" for="completion-rejection-reason">Alasan penolakan bukti *</label>
        <textarea id="completion-rejection-reason" class="form-control" rows="3" maxlength="1000" required placeholder="Jelaskan bagian yang harus diperbaiki teknisi."></textarea>
        <div style="display:flex;justify-content:flex-end;gap:8px;margin-top:12px;">
          <button type="button" class="btn btn-outline" onclick="openConfirmationDetail(${selectedConfirmationId})">Batal</button>
          <button type="button" class="btn btn-primary" style="background:#b91c1c;" onclick="handleRejectCompletion(${selectedConfirmationId})">Kirim Penolakan</button>
        </div>
      </div>
    `;

    const reasonInput = document.getElementById('completion-rejection-reason');
    if (reasonInput) {
      reasonInput.addEventListener('input', function() {
        this.value = this.value.replace(/[^a-zA-Z0-9\s!():?,.\/]/g, '');
      });
    }
  }

  function showToast(message) {
    const container = document.getElementById('toastContainer');
    const toast = document.createElement('div');
    toast.className = 'toast';
    toast.innerHTML = `
      <svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="#4ade80" stroke-width="2.5">
        <polyline points="20 6 9 17 4 12"/>
      </svg>
      <span></span>
    `;
    toast.querySelector('span').textContent = message;
    container.appendChild(toast);
    setTimeout(() => {
      toast.remove();
    }, 3500);
  }

  function setConfFilter(filter, elem) {
    currentConfFilter = filter;
    document.querySelectorAll('.filter-group:not([data-type-group]) .filter-btn').forEach(btn => {
      if (!btn.hasAttribute('data-type')) btn.classList.remove('active');
    });
    elem.classList.add('active');
    renderConfirmations();
  }

  function setConfTypeFilter(type, elem) {
    currentConfTypeFilter = type;
    document.querySelectorAll('.filter-btn[data-type]').forEach(btn => btn.classList.remove('active'));
    elem.classList.add('active');
    renderConfirmations();
  }

  async function reloadConfirmations() {
    await fetchConfirmations();
    showToast('Data konfirmasi teknisi telah diperbarui.');
  }

  async function fetchConfirmations() {
    try {
      const response = await fetch('/api/penugasan');
      const json = await response.json();
      if (json.success) {
        confData = json.data;
        renderConfirmations();
      }
    } catch (err) {
      console.error(err);
    }
  }

  async function handleApprove(confId) {
    try {
      const response = await fetch(`/api/penugasan/${confId}/approve`, {
        method: 'POST',
        headers: { 'Accept': 'application/json' }
      });
      const result = await response.json();
      if (!response.ok || result.success !== true) {
        throw new Error(result.message || 'Gagal menyetujui pekerjaan.');
      }

      await fetchConfirmations();
      closeConfirmationDetail();
      showToast('Pekerjaan berhasil divalidasi dan tiket ditutup.');
    } catch (error) {
      window.alert(error.message || 'Gagal menyetujui pekerjaan.');
    }
  }

  async function handleRejectCompletion(confId) {
    const reason = document.getElementById('completion-rejection-reason')?.value.trim();
    if (!reason) {
      showToast('Alasan penolakan wajib diisi.');
      return;
    }

    try {
      const response = await fetch(`/api/penugasan/${confId}/reject-completion`, {
        method: 'POST',
        headers: {
          'Accept': 'application/json',
          'Content-Type': 'application/json'
        },
        body: JSON.stringify({ rejection_reason: reason.trim() })
      });
      const result = await response.json();
      if (!response.ok || result.success !== true) {
        throw new Error(result.message || 'Gagal menolak bukti pekerjaan.');
      }

      await fetchConfirmations();
      closeConfirmationDetail();
      showToast('Pekerjaan dikembalikan ke teknisi untuk diperbaiki.');
    } catch (error) {
      window.alert(error.message || 'Gagal menolak bukti pekerjaan.');
    }
  }

  function renderConfirmations() {
    const container = document.getElementById('confirmationList');

    const inProgress = confData.filter(c => ['ditugaskan', 'diterima'].includes(c.status));
    const waitingApproval = confData.filter(c => c.status === 'menunggu_konfirmasi');
    const finished = confData.filter(c => c.status === 'selesai');
    const pendingCount = inProgress.length + waitingApproval.length;

    // Counts for report types
    const countAllType = confData.length;
    const countFasilitas = confData.filter(c => c.pengaduan?.kategori?.jenis === 'fasilitas').length;
    const countEthics = confData.filter(c => c.pengaduan?.kategori?.jenis && c.pengaduan?.kategori?.jenis !== 'fasilitas').length;

    const elTypeAll = document.getElementById('count-type-all');
    const elTypeFas = document.getElementById('count-type-fasilitas');
    const elTypeEth = document.getElementById('count-type-ethics');
    if (elTypeAll) elTypeAll.textContent = countAllType;
    if (elTypeFas) elTypeFas.textContent = countFasilitas;
    if (elTypeEth) elTypeEth.textContent = countEthics;

    document.getElementById('sidebar-pending-badge').textContent = pendingCount > 0 ? pendingCount : '';
    document.getElementById('count-total-conf').textContent = confData.length;
    document.getElementById('count-in-progress').textContent = inProgress.length;
    document.getElementById('count-finished').textContent = finished.length;

    const filtered = confData.filter(item => {
      // Filter Jenis Laporan (Fasilitas / Kode Etik)
      if (currentConfTypeFilter === 'fasilitas') {
        if (item.pengaduan?.kategori?.jenis !== 'fasilitas') return false;
      } else if (currentConfTypeFilter === 'kode_etik') {
        if (item.pengaduan?.kategori?.jenis === 'fasilitas') return false;
      }

      // Filter Status
      if (currentConfFilter === 'in_progress') {
        return ['diterima'].includes(item.status);
      }
      if (currentConfFilter === 'completed') return item.status === 'selesai';
      if (currentConfFilter === 'rejected') return item.status === 'ditolak';
      if (currentConfFilter === 'unverified') return item.status === 'menunggu_konfirmasi';
      if (currentConfFilter === 'unconfirmed') return item.status === 'ditugaskan';
      return true;
    });

    if (filtered.length === 0) {
      container.innerHTML = `
        <div style="grid-column: 1 / -1; text-align: center; padding: 50px 20px; background: white; border-radius: var(--radius-lg); border: 1px solid var(--border-color);">
          <svg width="48" height="48" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.5" style="color: var(--text-light); margin-bottom: 12px;">
            <path d="M21 15a2 2 0 0 1-2 2H7l-4 4V5a2 2 0 0 1 2-2h14a2 2 0 0 1 2 2z"/>
          </svg>
          <h4 style="color: var(--text-main); margin-bottom: 4px;">Belum Ada Pesan Konfirmasi</h4>
          <p style="color: var(--text-muted); font-size: 0.84rem;">Tidak ada pesan yang cocok dengan kategori filter saat ini.</p>
        </div>
      `;
      return;
    }

    container.innerHTML = filtered.map(item => {
      const isFinished = item.status === 'selesai';
      const isWaitingApproval = item.status === 'menunggu_konfirmasi';
      const techName = item.teknisi?.nama || (item.teknisi_id == 2 ? 'Bambang Teknisi' : 'Petugas / Teknisi');
      const isCounseling = ['konseling', 'etik'].includes(item.teknisi?.bidang) || item.teknisi?.role === 'guru_bk' || item.pengaduan?.kategori?.jenis !== 'fasilitas';
      const divisionName = isCounseling ? 'Bimbingan Konseling (Kode Etik)' : 'Divisi Sarpras (Lapangan)';
      const initials = techName.split(' ').map(n => n[0]).slice(0, 2).join('').toUpperCase();
      const taskId = Number(item.id);
      const isEthics = item.pengaduan?.kategori?.jenis && item.pengaduan?.kategori?.jenis !== 'fasilitas';
      const typeBadge = isEthics
        ? `<span class="badge" style="background: #fdf2f8; color: #db2777; border: 1px solid #fbcfe8; font-size: 0.68rem; margin-left: 6px;">Kode Etik</span>`
        : `<span class="badge" style="background: #eff6ff; color: #2563eb; border: 1px solid #bfdbfe; font-size: 0.68rem; margin-left: 6px;">Fasilitas</span>`;

      let statusBadge = '';
      if (isFinished) {
        statusBadge = `<span class="badge badge-resolved"><svg width="12" height="12" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="3"><polyline points="20 6 9 17 4 12"/></svg> Selesai</span>`;
      } else if (isWaitingApproval) {
        statusBadge = `<span class="badge" style="background:#fffbeb;color:#b45309;border:1px solid #fcd34d;">Menunggu Konfirmasi Admin</span>`;
      } else if (item.status === 'ditolak') {
        statusBadge = `<span class="badge" style="background:#fef2f2;color:#b91c1c;border:1px solid #fca5a5;">Ditolak</span>`;
      } else if (item.status === 'ditugaskan') {
        statusBadge = `<span class="badge" style="background: #fef2f2; color: #ef4444; border: 1px solid #fca5a5;">Belum Dikonfirmasi</span>`;
      } else {
        statusBadge = `<span class="badge badge-dispatched">Dalam Pengerjaan</span>`;
      }

      const logs = item.log_pengerjaans || [];
      const latestLog = logs.length > 0 ? logs[logs.length - 1].catatan_teknisi : (item.catatan_admin || 'Belum ada catatan');
      const urgency = item.urgency || item.pengaduan?.urgency || 'medium';
      const urgencyLabels = { urgent: 'Mendesak', medium: 'Sedang', low: 'Rendah' };
      const urgencyColors = {
        urgent: 'background:#fef2f2;color:#b91c1c;',
        medium: 'background:#fffbeb;color:#b45309;',
        low: 'background:#ecfdf5;color:#047857;'
      };
      const urgencyKey = Object.hasOwn(urgencyLabels, urgency) ? urgency : 'medium';
      const urgencyBadge = `<span style="display:inline-block;padding:3px 8px;border-radius:999px;font-size:.7rem;font-weight:700;${urgencyColors[urgencyKey]}">${urgencyLabels[urgencyKey]}</span>`;
      const recentProof = getLatestProofLog(item);
      const latestProofUrl = recentProof ? proofUrl(recentProof.photo_proof) : null;
      const proofMarkup = latestProofUrl
        ? `<div style="margin-top:8px;font-size:.8rem;">
            <button type="button" class="confirmation-preview-button" data-preview-url="${escapeHtml(latestProofUrl)}" data-preview-title="Foto bukti pekerjaan terbaru" style="padding:0;border:0;background:none;cursor:zoom-in;">
              <img src="${escapeHtml(latestProofUrl)}" alt="Foto bukti pekerjaan terbaru" style="display:block;width:120px;height:90px;object-fit:cover;margin-top:6px;border-radius:8px;">
            </button>
          </div>`
        : '';

      return `
        <div class="confirmation-card">
          <div class="confirmation-card-header">
            <div class="tech-info-chip">
              <div class="tech-avatar">${initials}</div>
              <div class="tech-details">
                <div class="name">${escapeHtml(techName)}</div>
                <div class="division">${divisionName}</div>
              </div>
            </div>
            <div>${statusBadge}</div>
          </div>

          <div style="border-top: 1px solid var(--border-color); padding-top: 12px;">
            <div style="display: flex; justify-content: space-between; align-items: center; margin-bottom: 4px;">
              <div>
                <span style="font-size: 0.75rem; font-weight: 700; color: var(--primary);">TUGAS-${escapeHtml(item.id)} (RPT-${escapeHtml(item.pengaduan_id)})</span>
                ${typeBadge}
              </div>
              <span style="font-size: 0.72rem; color: var(--text-light);">${new Date(item.created_at).toLocaleDateString()}</span>
            </div>
            <h4 style="font-size: 0.92rem; font-weight: 700; color: var(--text-main); margin-bottom: 8px;">${escapeHtml(item.pengaduan?.judul || '-')}</h4>
            <div style="margin-bottom:10px;">Urgensi: ${urgencyBadge}</div>
            
            <div class="timeline-note-box">
              <div style="font-size: 0.74rem; font-weight: 600; text-transform: uppercase; letter-spacing: 0.03em; color: var(--accent-teal); margin-bottom: 2px;">Catatan Terakhir:</div>
              ${escapeHtml(latestLog)}
            </div>
            ${proofMarkup || '<div style="margin-top:8px;font-size:.8rem;color:var(--text-muted);">Belum ada foto bukti penyelesaian.</div>'}

          </div>

          <div style="margin-top: auto; padding-top: 12px; border-top: 1px solid var(--border-color); display: flex; justify-content: space-between; align-items: center;">
            <span style="font-size: 0.72rem; color: var(--text-muted);">Tugas ID: ${escapeHtml(item.id)}</span>
            <button type="button" class="btn btn-outline btn-sm" onclick="openConfirmationDetail(${taskId})">
              ${isWaitingApproval ? 'Lihat / Validasi' : 'Lihat Detail'}
            </button>
          </div>
        </div>
      `;
    }).join('');

    container.querySelectorAll('.confirmation-preview-button').forEach(button => {
      button.addEventListener('click', () => openConfirmationImage(
        button.dataset.previewUrl,
        button.dataset.previewTitle
      ));
    });
  }

  document.addEventListener('DOMContentLoaded', () => {
    fetchConfirmations();
  });
</script>
@endsection
