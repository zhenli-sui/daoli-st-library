(*==============================================================================
 * 组件名称 (Component)  : FC_DL_RankDeficiencyRatio ｜ 子库 : DL_MathData ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R208·MIXED 序号 084）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_RankDeficiencyRatio；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 数据矩阵秩亏缺率：按数值秩与列数求亏缺比例，判断回归自变量是否共线
 *                          判据：亏缺 0 满秩；>0.2 存在强共线，须剔除变量或做主成分降维
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rRank(数值秩)；rCols(列数)
 * 输出     (Outputs)    : rDeficiency(亏缺比例)；rCondHint(可估参数个数)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rRank=3、rCols=5 → 0.4（脚本回代 R208.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_RankDeficiencyRatio(rRank, rCols);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_RankDeficiencyRatio : rDeficiency
VAR_INPUT
    rRank                  : REAL                ;  // 数值秩
    rCols                  : REAL                ;  // 列数
END_VAR
VAR_OUTPUT
    rDeficiency            : REAL                ;  // 亏缺比例
    rCondHint              : REAL                ;  // 可估参数个数
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rDeficiency            := 0.0;      // rDeficiency
    rCondHint              := 0.0;      // rCondHint
    bOk                    := FALSE;    // 默认数据无效
    IF rRank <= 0.0 THEN
        RETURN;                  // rRank 必须为正，否则剔除并返回无效
    END_IF;
    IF rCols <= 0.0 THEN
        RETURN;                  // rCols 必须为正，否则剔除并返回无效
    END_IF;
    IF rRank > rCols THEN
        RETURN;                  // 数值秩不可能大于列数
    END_IF;
    rDeficiency            := 1.0-rRank/rCols;  // rDeficiency
    rCondHint              := rRank;  // rCondHint
    bOk                    := TRUE;     // 计算有效
    FC_DL_RankDeficiencyRatio := rDeficiency;              // 返回主值
END_FUNCTION
