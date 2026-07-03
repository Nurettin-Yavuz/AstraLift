import 'package:flutter/material.dart';
import 'package:astralift/core/theme/app_fonts.dart';
import '../../core/theme/app_theme.dart';

class RehberIcerik {
  final String title;
  final IconData icon;
  final Color color;
  final List<RehberBolum> bolumler;

  RehberIcerik({
    required this.title,
    required this.icon,
    required this.color,
    required this.bolumler,
  });
}

class RehberBolum {
  final String altBaslik;
  final String icerik;
  final List<String> hareketler;

  RehberBolum({
    required this.altBaslik,
    required this.icerik,
    required this.hareketler,
  });
}

class SporcuRehberiEkrani extends StatelessWidget {
  const SporcuRehberiEkrani({super.key});

  @override
  Widget build(BuildContext context) {
    final List<RehberIcerik> rehberListesi = [
      RehberIcerik(
        title: 'Genel Antrenman Prensipleri',
        icon: Icons.lightbulb_outline_rounded,
        color: const Color(0xFFFFD600),
        bolumler: [
          RehberBolum(
            altBaslik: 'Tükenişe Yakınlık (RPE / RIR)',
            icerik: 'Setlerinizde hedeflediğiniz tekrar sayısına ulaştığınızda, formunuzu bozmadan 1-2 tekrar daha yapabilecek enerjinizin kalması (RIR 1-2) kas gelişimi için idealdir. Her seti tam tükenişe götürmek merkezi sinir sistemini aşırı yorar.',
            hareketler: ['RPE 8-9 hedefleri', 'RIR 1-2 kontrollü setler'],
          ),
          RehberBolum(
            altBaslik: 'Aşamalı Yükleme (Progressive Overload)',
            icerik: 'Kasların büyümeye devam etmesi için onlara her antrenmanda daha fazla yük bindirmelisiniz. Bunu ağırlığı artırarak, tekrar sayısını yükselterek veya set dinlenme sürelerini optimize ederek yapabilirsiniz.',
            hareketler: ['Haftalık ağırlık artışı', 'Set/Tekrar takibi'],
          ),
          RehberBolum(
            altBaslik: 'Beslenme ve Dinlenme İlişkisi',
            icerik: 'Kas lifleri antrenman sırasında hasar görür ve dinlenirken (özellikle uykuda) sentezlenen proteinlerle büyür. Günde kilo başına en az 1.6 - 2.0 gram protein almalı ve 7-8 saat kaliteli uyumalısınız.',
            hareketler: ['Kilo x 1.8g Protein', 'Günde 8 Saat Uyku'],
          ),
        ],
      ),
      RehberIcerik(
        title: 'Göğüs (Pectoralis) Hedefleri',
        icon: Icons.fitness_center_rounded,
        color: const Color(0xFFE11D48),
        bolumler: [
          RehberBolum(
            altBaslik: 'Üst Göğüs (Klavikular Lifler)',
            icerik: 'Göğsün üst kısmındaki lifler yukarıya doğru uzanır. Bu lifleri hedeflemek için yukarı eğimli (30-45 derece incline) açılar kullanmalısınız.',
            hareketler: ['Incline Dumbbell Press', 'Incline Bench Press', 'Low-to-High Cable Fly'],
          ),
          RehberBolum(
            altBaslik: 'Orta Göğüs (Sternal Lifler)',
            icerik: 'Göğsün ana kütlesini oluşturan yatay liflerdir. Düz zemin itiş hareketleri bu bölge için en verimli egzersizlerdir.',
            hareketler: ['Flat Bench Press', 'Flat Dumbbell Press', 'Chest Press Machine'],
          ),
          RehberBolum(
            altBaslik: 'Alt Göğüs (Kostal Lifler)',
            icerik: 'Göğsün alt sınırını belirleyen liflerdir. Aşağı doğru itişler veya kolların aşağıya kapandığı açılar bu lifleri maksimum çalıştırır.',
            hareketler: ['Decline Press', 'Dips', 'High-to-Low Cable Crossover'],
          ),
        ],
      ),
      RehberIcerik(
        title: 'Omuz (Deltoid) Analizi',
        icon: Icons.shield_outlined,
        color: const Color(0xFF0284C7),
        bolumler: [
          RehberBolum(
            altBaslik: 'Ön Omuz (Anterior Deltoid)',
            icerik: 'Başımızın üzerine doğru yaptığımız pres ve itiş hareketlerinde çok aktiftir. Göğüs preslerinde de ikincil olarak çalışır.',
            hareketler: ['Overhead Press (Military Press)', 'Dumbbell Shoulder Press', 'Front Raise'],
          ),
          RehberBolum(
            altBaslik: 'Yan Omuz (Lateral Deltoid)',
            icerik: 'Geniş omuz ve V-Taper (üçgen vücut) görüntüsü için en kritik bölgedir. Yana açış hareketleri doğrudan burayı hedefler.',
            hareketler: ['Dumbbell Lateral Raise', 'Cable Lateral Raise', 'Upright Row'],
          ),
          RehberBolum(
            altBaslik: 'Arka Omuz (Posterior Deltoid)',
            icerik: 'Omuza 3 boyutlu derinlik kazandırır ve omuz sağlığı ile duruş bozuklukları için en ihmal edilmemesi gereken bölgedir.',
            hareketler: ['Face Pull', 'Reverse Pec Deck Fly', 'Bent-Over Lateral Raise'],
          ),
        ],
      ),
      RehberIcerik(
        title: 'Arka Kol (Triceps) Rehberi',
        icon: Icons.trending_down_rounded,
        color: const Color(0xFFAB47BC),
        bolumler: [
          RehberBolum(
            altBaslik: 'Uzun Baş (Long Head)',
            icerik: 'Arka kolun en büyük kısmıdır. Kolunuzu başınızın üzerine kaldırdığınız (overhead) hareketlerde maksimum gerilim altındadır.',
            hareketler: ['Skull Crusher', 'Overhead Dumbbell Extension', 'Overhead Cable Extension'],
          ),
          RehberBolum(
            altBaslik: 'Yanal Baş (Lateral Head)',
            icerik: 'Arka koldaki "at nalı" görüntüsünü veren dış kısımdır. Aşağıya doğru yapılan pushdown hareketlerinde çok aktiftir.',
            hareketler: ['Rope Pushdown', 'Bar Pushdown', 'Dips'],
          ),
          RehberBolum(
            altBaslik: 'İçsel Baş (Medial Head)',
            icerik: 'Genel dirsek dengesini ve itiş gücünün son noktasını destekler. Dar tutuş hareketlerde aktifleşir.',
            hareketler: ['Close Grip Bench Press', 'Diamond Push-up'],
          ),
        ],
      ),
      RehberIcerik(
        title: 'Pazu (Biceps Brachii) Rehberi',
        icon: Icons.star_rounded,
        color: const Color(0xFF42A5F5),
        bolumler: [
          RehberBolum(
            altBaslik: 'Uzun Baş (Dış Bölge)',
            icerik: 'Pazunun tepe noktasını (peak) oluşturur. Dirsekler gövdenin arkasındayken biceps uzun başı daha fazla esner.',
            hareketler: ['Incline Dumbbell Curl', 'Drag Curl', 'Hammer Curl'],
          ),
          RehberBolum(
            altBaslik: 'Kısa Baş (İç Bölge)',
            icerik: 'Pazunun genişliğini ve iç doluluğunu sağlar. Dirsekler gövdenin önündeyken biceps kısa başı daha aktif çalışır.',
            hareketler: ['Preacher Curl', 'Spider Curl', 'Concentration Curl'],
          ),
          RehberBolum(
            altBaslik: 'Brachialis Kasları',
            icerik: 'Biceps ve triceps arasında yer alan derin kastır. Geliştiğinde pazuyu yukarı iterek kolun daha kalın görünmesini sağlar.',
            hareketler: ['Dumbbell Hammer Curl', 'Reverse Grip Barbell Curl'],
          ),
        ],
      ),
      RehberIcerik(
        title: 'Bacak (Lower Body) Yapısı',
        icon: Icons.accessibility_new_rounded,
        color: const Color(0xFF66BB6A),
        bolumler: [
          RehberBolum(
            altBaslik: 'Quadriceps (Ön Bacak)',
            icerik: 'Diz ekleminin açılmasıyla (ekstansiyon) çalışır. Squat türevleri ve leg press bu bölgenin gelişiminde liderdir.',
            hareketler: ['Back Squat', 'Leg Press', 'Hack Squat', 'Leg Extension'],
          ),
          RehberBolum(
            altBaslik: 'Hamstrings (Arka Bacak)',
            icerik: 'Dizlerin bükülmesi ve kalçanın geriye itilmesiyle çalışır. Romanian Deadlift gibi kalça menteşe (hip hinge) hareketleri çok verimlidir.',
            hareketler: ['Romanian Deadlift', 'Lying Leg Curl', 'Seated Leg Curl'],
          ),
          RehberBolum(
            altBaslik: 'Glutes (Kalça Kasları)',
            icerik: 'Vücudun en güçlü itiş kaslarındandır. Ağır kalça itişleri ve tek bacak egzersizleri bu lifleri hedefler.',
            hareketler: ['Hip Thrust', 'Bulgarian Split Squat', 'Sumo Deadlift'],
          ),
          RehberBolum(
            altBaslik: 'Calves (Kalf Kasları)',
            icerik: 'Parmak uçlarında yükselme hareketleriyle çalışır. Yavaş negatifler ve tepe noktasında sıkıştırmalar çok önemlidir.',
            hareketler: ['Standing Calf Raise', 'Seated Calf Raise'],
          ),
        ],
      ),
    ];

    return Scaffold(
      backgroundColor: context.scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back_ios_new_rounded, color: context.textColor),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Text(
          'SPORCU REHBERİ',
          style: AppFonts.barlowCondensed(
            fontSize: 26,
            color: context.textColor,
            letterSpacing: 2,
          ),
        ),
        centerTitle: true,
      ),
      body: Stack(
        children: [
          Positioned(
            top: -100,
            left: -100,
            child: Container(
              width: 300,
              height: 300,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    context.primaryColor.withValues(alpha: 0.08),
                    Colors.transparent,
                  ],
                ),
              ),
            ),
          ),
          ListView.builder(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            itemCount: rehberListesi.length,
            itemBuilder: (context, index) {
              final rehber = rehberListesi[index];
              return Container(
                margin: const EdgeInsets.only(bottom: 16),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: context.textColor10),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.02),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Material(
                  color: context.cardColor,
                  borderRadius: BorderRadius.circular(20),
                  clipBehavior: Clip.antiAlias,
                  child: ListTile(
                    contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                    leading: Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: rehber.color.withValues(alpha: 0.15),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        rehber.icon,
                        color: rehber.color,
                        size: 24,
                      ),
                    ),
                    title: Text(
                      rehber.title.toUpperCase(),
                      style: AppFonts.barlowCondensed(
                        fontSize: 20,
                        color: context.textColor,
                        letterSpacing: 1.5,
                      ),
                    ),
                    subtitle: Text(
                      '${rehber.bolumler.length} alt başlık listeleniyor',
                      style: AppFonts.nunito(
                        fontSize: 12,
                        color: context.textColor54,
                      ),
                    ),
                    trailing: Icon(
                      Icons.arrow_forward_ios_rounded,
                      size: 16,
                      color: context.textColor38,
                    ),
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => RehberDetayEkrani(rehber: rehber),
                        ),
                      );
                    },
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

class RehberDetayEkrani extends StatelessWidget {
  final RehberIcerik rehber;

  const RehberDetayEkrani({super.key, required this.rehber});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back_ios_new_rounded, color: context.textColor),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Text(
          rehber.title.toUpperCase(),
          style: AppFonts.barlowCondensed(
            fontSize: 24,
            color: context.textColor,
            letterSpacing: 1.5,
          ),
        ),
        centerTitle: true,
      ),
      body: Stack(
        children: [
          Positioned(
            top: -100,
            right: -100,
            child: Container(
              width: 250,
              height: 250,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    rehber.color.withValues(alpha: 0.1),
                    Colors.transparent,
                  ],
                ),
              ),
            ),
          ),
          ListView.builder(
            padding: const EdgeInsets.all(20),
            itemCount: rehber.bolumler.length,
            itemBuilder: (context, index) {
              final bolum = rehber.bolumler[index];
              return Container(
                margin: const EdgeInsets.only(bottom: 20),
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: context.cardColor,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: context.textColor10),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      bolum.altBaslik,
                      style: AppFonts.nunito(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: rehber.color,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      bolum.icerik,
                      style: AppFonts.nunito(
                        fontSize: 14,
                        color: context.textColor70,
                        height: 1.5,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'ÖNERİLEN EGZERSİZLER',
                      style: AppFonts.barlowCondensed(
                        fontSize: 12,
                        color: context.textColor38,
                        letterSpacing: 1.5,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: bolum.hareketler.map((hareket) {
                        return Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                          decoration: BoxDecoration(
                            color: rehber.color.withValues(alpha: 0.08),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: rehber.color.withValues(alpha: 0.15)),
                          ),
                          child: Text(
                            hareket,
                            style: AppFonts.nunito(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: rehber.color,
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  ],
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}
