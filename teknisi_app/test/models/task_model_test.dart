import 'package:flutter_test/flutter_test.dart';
import 'package:teknisi_app/models/task_model.dart';

void main() {
  test('reads the report attachment from a technician task', () {
    final task = PenugasanModel.fromJson({
      'id': 5,
      'pengaduan_id': 12,
      'teknisi_id': 3,
      'status': 'ditugaskan',
      'urgency': 'medium',
      'pengaduan': {
        'judul': 'Foto laporan fasilitas',
        'lokasi_kejadian': 'Ruang Kelas',
        'deskripsi': 'Laporan fasilitas dengan bukti foto.',
        'file_bukti_url': 'http://localhost:8000/storage/bukti/laporan.jpg',
      },
    });

    expect(
      task.reportPhotoUrl,
      'http://localhost:8000/storage/bukti/laporan.jpg',
    );
  });
}
