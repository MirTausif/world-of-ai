import 'package:flutter/material.dart';

import '../data/game_data.dart';
import '../game/finance.dart';
import '../game/game_state.dart';
import 'ui.dart';

String _m(double v) => '\$${shortFact(Fact(v, false))}';

Widget _button(String text, VoidCallback? onTap) => Padding(
    padding: const EdgeInsets.only(right: 6),
    child: OutlinedButton(onPressed: onTap, child: Text(text)));

Widget dealsPanel(GameState g, GameData d) => ListenableBuilder(
      listenable: g,
      builder: (context, _) {
        if (!g.founded) return const Text('Found your company first.');
        final f = g.finance, block = f.roundBlock(g);
        return ListView(shrinkWrap: true, children: [
          Text('Company value: ${_m(f.valuation(g))}   '
              'You own: ${(f.founderShare * 100).toStringAsFixed(1)}%'),
          if (g.money < 0)
            Text('No cash! Fix it in ${debtLimit - f.debtDays} days.',
                style: const TextStyle(color: Colors.red)),
          if (block == null)
            _button(
                '${rounds[f.stage].name}: get ${_m(f.preMoney(g) * 0.25)} '
                'for 20%',
                () => f.raise(g))
          else
            Text(block),
          _button(
              f.public
                  ? 'Listed on the stock market'
                  : 'IPO (needs ${_m(ipoValue)} value, ${_m(ipoArr)} revenue)',
              f.canIpo(g) ? () => f.ipo(g) : null),
          const Divider(),
          for (final c in g.rivals(d))
            if (f.worth(c, g.today) != null) ...[
              Text('${c.name}  ${_m(f.worth(c, g.today)!)}'
                  '${f.stakes[c.name] == null ? '' : '  (you own ${(f.stakes[c.name]! * 100).round()}%)'}'),
              if (f.stakes[c.name] != 1)
                Wrap(children: [
                  _button(
                      'Invest 1%: ${_m(f.investPrice(c, g.today))}',
                      g.money >= f.investPrice(c, g.today) &&
                              (f.stakes[c.name] ?? 0) < 0.095
                          ? () => f.invest(g, d, c)
                          : null),
                  if (f.stakes[c.name] != null)
                    _button('Sell', () => f.sell(g, d, c)),
                  _button(
                      'Acquire: ${_m(f.buyPrice(c, g.today))}',
                      g.money >= f.buyPrice(c, g.today)
                          ? () => f.acquire(g, d, c)
                          : null),
                ]),
            ],
        ]);
      },
    );
