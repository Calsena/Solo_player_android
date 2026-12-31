# Solo Player: Status Effects, Buffs, Debuffs, at Immunity

Ang mga numero rito ay panimulang mungkahi at puwede pang baguhin.

## 1. Mga tawag

- **Buff**: nakakatulong. **Debuff**: nakakasama.
- **CC (crowd control)**: pumipigil sa galaw o aksyon.
- **DoT (damage over time)**: bawas HP bawat segundo.
- **Cleanse**: nag-aalis ng debuff na tumama na. **Immunity**: hindi tatamaan habang aktibo. **Resist**: pinaiikli o binabawasan lang.

## 2. Debuffs

| Effect | Grupo | Ginagawa | Tagal | Sa code |
|---|---|---|---|---|
| Stun | CC | Hindi makagalaw o makaatake | 1-2s | Meron |
| Sleep | CC | Tulog, gising kapag tinamaan | 4s | Meron |
| Root | CC | Hindi makalakad | 3s | Meron |
| Slow | CC | Mas mabagal | 3-5s | Meron |
| Taunt | CC | Napipilitang atakihin ang pet | 5s | Meron |
| Paralysis | CC | 30% na pumalya ang bawat atake | 5s | Meron |
| Freeze | CC | Hindi makagalaw, +50% damage sa susunod na tama | 2s | Meron |
| Silence | CC | Hindi makagamit ng skill | 4s | Meron |
| Fear | CC | Tumatakbo palayo | 2s | Meron |
| Poison | DoT | Bawas HP bawat segundo | 3-6s | Meron |
| Burn | DoT | Bawas HP bawat segundo | 8s | Meron |
| Tempest | DoT | Ipo-ipong sumusunod | 6s | Meron |
| Bleed | DoT | Doble ang damage habang gumagalaw | 5s | Meron |
| Blind | Pahina | 40% na sumablay | 4s | Meron |
| Curse | Pahina | Kalahati ang heal | 8s | Meron |
| Armor Break | Pahina | +30% damage na natatanggap | 6s | Meron |

## 3. Buffs

| Buff | Ginagawa | Sa code |
|---|---|---|
| Guard | Bawas damage na natatanggap | Meron |
| Might | Dagdag attack | Meron |
| Haste | Mas mabilis umatake | Meron |
| Reflect | Binabalik ang bahagi ng damage | Meron |
| Regen | Dagdag HP bawat segundo | Meron |
| Shield | Sumasalo ng damage hanggang maubos | Meron |
| Focus | Mas maikling skill cooldown | Meron |

## 4. Saan manggagaling

| Source | Papel | Tagal |
|---|---|---|
| Potion | Immunity at cleanse, panandalian at malakas | 30s hanggang 20 min |
| Food | Resist at maliit na buff | 10 min |
| Gear set | Resist sa 8 piraso at kumpleto | Habang suot |
| Enchantment | Chance na mag-debuff (weapon), resist (armor, accessories) | Habang suot |

Panuntunan: ang resist mula sa lahat ng source ay hanggang **70%** lang. Ang buong immunity ay galing lang sa potion.

## 5. Potions: PVE (mungkahi)

| Potion | Epekto | Tagal | Cooldown | Sangkap |
|---|---|---|---|---|
| Antidote | Cleanse at immune sa Poison at Bleed | 60s | 90s | 3 Uncommon herbs, 1 Uncommon fish |
| Burn Salve | Cleanse at immune sa Burn at Freeze | 60s | 90s | 3 Rare herbs, 1 Rare fish |
| Clarity Tonic | Cleanse at immune sa Sleep, Silence, Blind, Fear | 60s | 120s | 3 Epic herbs, 2 Epic fish |
| Iron Will Draught | Cleanse at immune sa Stun, Root, Slow, Paralysis | 30s | 180s | 3 Legendary herbs, 2 Legendary fish, 1 boss Essence |
| Purify Elixir | Cleanse ng lahat ng debuff, walang immunity | agad | 60s | 3 Rare herbs, 1 boss Essence |
| Battle Tonic | +20% attack | 60s | 120s | 3 Epic herbs, 2 Epic fish |
| Stone Tonic | -20% damage na natatanggap | 60s | 120s | 3 Epic herbs, 2 Epic fish |

- Isang immunity potion lang ang aktibo; papalitan ng bago ang dati.
- Ang ultimate ng boss ay **tumatama pa rin**: nababawasan lang nang kalahati ang tagal ng debuff nito.

## 6. Potions: PVP

Nananatili ang tatlong potion mo. Ang idadagdag lang ay kung ano ang sakop nila.

| Potion | Damage | Debuffs | SP at cooldown | Tagal |
|---|---|---|---|---|
| Black HP | Immune | **Tumatama pa rin** | normal | 10 min |
| Black SP | normal | Immune sa Silence lang | Infinite SP, -50% cd | 10 min |
| White | Immune | Immune sa lahat | Infinite SP, -80% cd | 20 min |

- Panlaban sa Black HP: CC (puwedeng i-stun o i-freeze habang hindi pa tapos ang tagal).
- Isang PVP potion lang bawat laban. Walang pet; ang passive ng pet ay idadagdag sa character.
- Bawal ang PVE potions sa PVP.

## 7. Kailangan pang pagpasyahan

1. Kapag parehong naka-White ang dalawa, walang tatamaan. Mungkahi: **tabla** pagkalipas ng 3 minuto, o 5 segundo lang ang damage immunity sa bawat 60s.
2. 20 minuto ba talaga ang White sa isang laban?
3. Tama ba na CC ang panlaban sa Black HP?

## 8. Ayos ng paggawa

1. Icons na may timer ng buff at debuff (HUD at enemy frame).
2. PVE potions, cleanse, at immunity.
3. Mga bagong debuff: Paralysis, Freeze, Silence, atbp.
4. Food at enchantment: resist at debuff chance.
5. Gear sets.
6. PVP potions, kapag may online na.

## 9. Enchantment at food (nasa laro na)

| Weapon enchant | Debuff | Chance I/II/III |
|---|---|---|
| Venom Edge | Poison | 3/6/10% |
| Ember Edge | Burn | 3/6/10% |
| Chill Edge | Slow | 3/6/10% |
| Shock Edge | Paralysis | 3/6/10% |
| Frost Edge | Freeze | 3/6/10% |
| Rending Edge | Bleed | 3/6/10% |
| Hush Edge | Silence | 3/6/10% |
| Shatter Edge | Armor Break | 3/6/10% |

| Armor enchant | Sakop | Resist I/II/III |
|---|---|---|
| Antivenom | Poison and Bleed | 10/20/30% |
| Weatherproof | Burn, Freeze, Tempest | 10/20/30% |
| Steadfast | Stun, Root, Slow, Paralysis, Armor Break | 10/20/30% |
| Clear Mind | Sleep, Silence, Blind, Fear, Curse | 10/20/30% |

| PVE luto | Resist sa Common (hanggang x10) |
|---|---|
| Bento | Poison, Bleed 4% |
| Curry | Burn, Freeze, Tempest 4% |
| Jerky | Stun, Root, Slow, Paralysis, Armor Break 4% |
| Sushi | Sleep, Silence, Blind, Fear, Curse 4% |
| Broth | Lahat 2% |

Hanggang 70% ang kabuuang resist. Pinaiikli nito ang debuff sa character, hindi sa pet.

## 10. Gear set resist (nasa laro na)

8 piraso: 15%. Kumpleto: 30%.

| Resist | Set focus |
|---|---|
| Poison, Bleed | Max HP, HP Regen, Lifesteal, Gold and Drops, Attack and Max HP, Potion Effect, Mob Damage |
| Burn, Freeze, Tempest | Boss Damage, Defense and Max HP, Elemental Damage, Revenge, Execute, First Strike, Gathering |
| Stun, Root, Slow, Paralysis, Armor Break | Attack, Defense, Attack Speed, Attack and Defense, Stamina, Damage Reduction |
| Sleep, Silence, Blind, Fear, Curse | Critical Rate, Skill Damage, Cooldown, Dodge, XP Gain, Critical Damage, Pet Damage, Berserk, Taming |
| Lahat (kalahati ang halaga) | All Stats |
