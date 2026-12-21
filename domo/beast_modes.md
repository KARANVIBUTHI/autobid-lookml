# Beast Modes (saved to the DataSet)

| Name | Formula | Format |
|---|---|---|
| Conversion Rate | `SUM(`IS_SOLD`) / SUM(`IS_ELIGIBLE`)` | Percent |
| GMV | `SUM(`SALE_PRICE`)` | Currency |
| Median Sale Price | `MEDIAN(`SALE_PRICE`)` | Currency |
| Fee Revenue | `SUM(`BUYER_FEE`) + SUM(`SELLER_FEE`)` | Currency |
| Units Sold | `SUM(`IS_SOLD`)` | Number |

Cancelled listings are excluded from the conversion denominator (IS_ELIGIBLE),
matching the LookML `conversion_rate` measure.

Saving them to the DataSet (not to one card) keeps one definition for every
card, so numbers can't drift between cards.
