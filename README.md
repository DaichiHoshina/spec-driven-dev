# spec-driven-dev

[English](README.en.md)

仕様を PR 単位の Phase に分け、設計を理解してから Phase を 1 つずつ実装する、spec 駆動開発の Claude Code plugin です (v0.8.0)。skill と成果物は日本語です。

## 解決したい課題

AI に実装を任せると、次のことが起きがちです。

- 仕様が曖昧なまま実装が進み、手戻りが出る
- 差分が大きくなり、人がレビューしきれない
- なぜその実装にしたのかが残らない

この plugin は、人が決めることを実装の前に済ませ、1 回に扱う変更を小さく保つことで、これに対処します。

## 進め方

PRD (要件) → Design Doc (振る舞いの仕様) → 作業計画書 (PR への分割) の順に文書を作り、Phase ごとに設計の説明、実装、レビュー、コードの説明を繰り返します。1 Phase が 1 PR です。

## 設計の理由

| 決めたこと | 理由 |
|---|---|
| 振る舞いを受け入れ条件の表で先に固定し、実装方法と分けて書く | 仕様の議論と実装の議論が混ざると、何に合意したかが分からなくなるため |
| 1 Phase = 1 PR とし、想定の変更行数の上限 (初期値 400 行) を script で検査する | 人がレビューできる大きさに保つため |
| 機械で判定できる項目は script で検査する | 毎回同じ基準で判定し、人は判断が必要な点に集中するため |
| 実装の前後に、設計とコードの説明と確認の問いを置く | 作った本人が説明できない変更を減らすため |
| 実装とは別のエージェントが、観点を分けてレビューする | 書いた側の思い込みを持ち込まないため |

## 導入

Claude Code の session で次の 2 つを実行します。

```text
/plugin marketplace add DaichiHoshina/spec-driven-dev
/plugin install sdd@spec-driven-dev
```

session 内の `/plugin install` は、plugin の詳細画面を開きます。scope (user / project) を決めてからインストールしてください。shell からは `claude plugin install sdd@spec-driven-dev` でもインストールできます。

インストールしたら、導入先の repo で `/sdd:init` を実行します。設定 file (`.sdd/config.yml`) と成果物の置き場所 (`.sdd/specs/`) を作ります。既にある file は変更しません。

### plugin の更新

自分で追加した marketplace は、初期状態では自動更新されません。新しい版に更新するときは次の順に実行します。

1. `/plugin marketplace update spec-driven-dev` で一覧を更新する
2. `/plugin` の Installed タブで sdd を開き、Update now を押す (shell からは `claude plugin update sdd@spec-driven-dev`)
3. `/reload-plugins` で、実行中の session に反映する

自動更新にしたいときは、`/plugin` の Marketplaces タブで spec-driven-dev を開き、Enable auto-update を押します。

## コマンド

PRD から PR までは、次の順に進めます。

| 順 | コマンド | すること |
|---|---|---|
| 1 | `/sdd:init` | 設定 file と成果物の置き場所を作る |
| 2 | `/sdd:prd` | 対話で要件を集めて PRD を作る |
| 3 | `/sdd:design` | 受け入れ条件の表で振る舞いを固定した Design Doc を作る |
| 4 | `/sdd:plan` | Design Doc を 1 Phase = 1 PR の作業計画書に分ける |
| 5 | `/sdd:phase-design` | Phase 1 つの実装方法を、既存 code を調べてから決める (判断の無い Phase では省く) |
| 6 | `/sdd:explain` | 実装前に Phase の設計を説明する |
| 7 | `/sdd:implement` | Phase を 1 つ実装し、完了条件を command で確かめる |
| 8 | `/sdd:review` | Phase の差分を 4 つの観点で並列に review する。`/sdd:implement` が続けて実行する。PRD・Design Doc・作業計画書・Phase 詳細設計に当てると、引き継ぎ確認になる |
| 9 | `/sdd:explain` | review の後に PR を draft で作り、差分のコードの説明と自分の認識を突き合わせる。合ったら draft を解除してレビューを依頼する |
| - | `/sdd:status` | 機能ごとの Phase の進み具合と、この後に実行するコマンドを表示する |

5 から 9 を Phase ごとに繰り返します。PR は利用者が作ります。この plugin は PR を作りません。

PR 1 つで済む変更は、`/sdd:prd --compact` と `/sdd:plan --compact` で文書をまとめられます。

## 前提

手順は言語・アーキテクチャ・code の置き場所を問いません。Web API、CLI、library、batch、フロントエンドのどれでも使えます。検査 script と同梱の指針には、対象を絞った部分があります。

- 設計書の Implementation Surface は、作るものに合う表だけを置きます。Web API が無ければ API の表を、画面が無ければ画面の表を作らず、検査はその項目を対象なしとして通します
- 言語別の開発指針 (`/sdd:review` の観点の 1 つ) は、`guidelines/languages/extensions.tsv` の拡張子の対応表で選びます。同梱しているのは Go と TypeScript の指針で、表に行が無い言語ではその観点を指針なしで行います
- 作業計画書の Change Map は、repo が宣言する層名 (宣言が無ければ module / package などの実在する構成単位) で書きます。特定の architecture を前提にしません
- `/sdd:status` は既定で GitHub CLI (`gh`) に PR の有無を問い合わせます。GitLab など GitHub 以外では、設定 file の `pr_check_command` で確かめ方を差し替えます
- 表の列幅の整形は任意です。repo で使っている markdown の整形 tool (prettier など) があれば使います
- 保存データの検査の一部は RDB を前提にしています。制約を削除・緩和するときの検査は MySQL のロック (`SELECT ... FOR UPDATE`、gap lock) で説明しており、PostgreSQL では読み替えが要ります。table を読む箇所の数え上げ (`scripts/table-readers.sh`) は SQL の文字列 (`FROM` / `JOIN`) だけを数えるので、ORM を使う repo や RDB を使わない repo では呼び出し元を別に調べてください
- 設計書の HTTP status の検査は WARN だけで、Web API でない変更では該当しません

## 使わない場面

この plugin は、PR が 2 本以上に分かれる大きさの開発を対象にしています。typo の修正や 1 file の小さな修正は、PRD から始めずに直接実装してください。

## 設定

`.sdd/config.yml` の項目です。

| key | 初期値 | 意味 |
|---|---|---|
| `specs_dir` | `.sdd/specs` | 成果物を置く dir。機能ごとに sub dir を作る |
| `max_lines` | `400` | 1 PR の想定の変更行数の上限 (テストを除く) |
| `test_paths` | なし | 変更行数から除くテスト file の path pattern |
| `branch_pattern` | なし | Phase の branch 名の形 (例: `phase/<PR>-<slug>`)。未記入なら名前があるかだけを検査する |
| `rules` | なし | review の「repo の規約」のエージェントが読む規約 file。未記入なら `.claude/rules/` の file を読む |
| `pr_check_command` | なし | `/sdd:status` が PR の有無を確かめる command。`{branch}` に branch 名が入る。終了コード 0 で何か表示すれば PR あり、何も表示しなければ PR なし、0 以外なら確認できなかった扱い。未記入なら `gh pr list` で確かめる (例: `glab mr list --source-branch {branch} --all --output json | jq '.[].iid'`) |

環境変数 `SDD_REVIEW_DATA_DIR` で、review の「過去の指摘」のエージェントが読む指摘データの dir を指定できます。初期値は `~/.config/sdd/review-data/` です。指摘データはチームの過去の review から作る file で、社内情報を含むので repo には置きません。dir に file が無ければ、このエージェントは起動しません。

雛形を repo 独自のものにしたいときは、`.sdd/templates/<prd|design|plan|phase-design>.md` に同じ名前の file を置きます。

## 開発

```bash
bats tests/                          # script と skill の test
bash scripts/check-local-paths.sh    # 個人の環境の path が混ざっていないか
claude plugin validate .             # plugin の定義の検査
```

リリースするときは `.claude-plugin/plugin.json` の `version` を上げます。version が同じままだと、利用者が更新しても新しい commit が届きません。

## License

[MIT](LICENSE)

`guidelines/languages/go-modern-idioms.md` には、第三者の資料をもとにした部分があります。出典とライセンスは [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md) にあります。
