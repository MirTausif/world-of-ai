import 'package:flutter/material.dart';

import '../data/game_data.dart';
import '../game/expansion.dart';
import '../game/game_state.dart';
import 'ui.dart';
import 'panels.dart';

Widget expansionPanel(GameState g, Country c) => ListenableBuilder(
      listenable: g,
      builder: (context, _) {
        final x = g.expansion, i = c.iso3;
        final office = x.permit(c, g), center = x.permit(c, g, center: true);
        Widget button(String text, VoidCallback? f) => Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: FilledButton(onPressed: f, child: Text(text)));
        return ListView(shrinkWrap: true, children: [
          message('Cash ${usd(g.money)}\n'
              'Office: ${office.name}. Data center: ${center.name}.'),
          if (office == Permit.needed || center == Permit.needed) ...[
            message('Government permit: ${usd(permitFee)}, $permitDays days. '
                'Needs Public Trust $permitTrust.'),
            x.waiting.containsKey(i)
                ? message('Waiting: ${x.waiting[i]} days')
                : button('Apply for permit', () => x.apply(g, c)),
          ],
          if (i != g.headquarters?.iso3) ...[
            message('Office: ${usd(x.officeCost(c))} now, '
                '${usd(x.officeMonthly(c))} a month.\n'
                'Benefit: more users. Risk: higher monthly cost.'),
            x.offices.contains(i)
                ? message('Office is open.')
                : button('Open office',
                    office == Permit.allowed ? () => x.openOffice(g, c) : null),
          ],
          message('Data center (1 MW): ${usd(x.centerCost(c, g.today.year))}, '
              '${x.buildDays(c)} days.\nBenefit: own your GPUs. '
              'Risk: very expensive; GPUs cost extra.'),
          x.centers.contains(i)
              ? message('Data center is running.')
              : x.building.containsKey(i)
                  ? message('Building: ${x.building[i]} days left')
                  : button('Build data center',
                      center == Permit.allowed ? () => x.build(g, c) : null),
          if (x.centers.isNotEmpty) ...[
            message('Own GPUs: ${x.owned} of ${x.slots(g.today.year)}'),
            button('Buy 64 GPUs (${usd(64 * gpuPrice)})', () => x.buy(g, 64)),
          ],
        ]);
      },
    );
