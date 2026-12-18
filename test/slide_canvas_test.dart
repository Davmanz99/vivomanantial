import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vivo_manantial/core/theme/app_theme.dart';
import 'package:vivo_manantial/features/presenter/domain/presenter_models.dart';
import 'package:vivo_manantial/features/presenter/presentation/widgets/slide_canvas.dart';

void main() {
  testWidgets('a long verse fits its slide under the app theme and a large text size', (tester) async {
    const verse = 'Porque de tal manera amó Dios al mundo, que ha dado a su Hijo unigénito, '
        'para que todo aquel que en él cree, no se pierda, mas tenga vida eterna.';
    await tester.pumpWidget(MaterialApp(
      theme: AppTheme.dark(Colors.indigo),
      home: MediaQuery(
        data: const MediaQueryData(textScaler: TextScaler.linear(1.3)),
        child: Center(
          child: SizedBox(
            width: 480,
            child: SlideCanvas(
              theme: StageTheme.all.first,
              scale: 1.4,
              slide: const PresenterSlide(text: verse, heading: 'Juan 3:16-18', label: 'Juan 3:16'),
            ),
          ),
        ),
      ),
    ));

    final paragraph = tester.renderObject<RenderParagraph>(find.text(verse));
    // The text box on the 1600×900 stage: 88 from the top, 81 from the bottom.
    expect(paragraph.size.height, lessThanOrEqualTo(900 - 88 - 81));
    expect(paragraph.didExceedMaxLines, isFalse);
    final painter = TextPainter(
      text: paragraph.text,
      textDirection: TextDirection.ltr,
      textAlign: TextAlign.center,
      textScaler: paragraph.textScaler,
    )..layout(maxWidth: paragraph.constraints.maxWidth);
    expect(painter.height, lessThanOrEqualTo(paragraph.constraints.maxHeight + 0.5),
        reason: 'the text needs more room than the slide gives it');
  });
}
