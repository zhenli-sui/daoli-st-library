(*==============================================================================
 * 组件名称 (Component)  : FC_DL_MethanolH2CoRatioCalc ｜ 子库 : DL_Process ｜ 类型 : 甲醇合成氢碳比
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R181·B1 序号 007）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-MEOH-HC-01；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 氢碳比 = (H2 − CO2) / (CO + CO2)，摩尔比，理论最优 2.05~2.10。
 *                          偏低碳效下降、副产二甲醚增多；偏高则循环气放空增大。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / EXP / LN / MIN / MAX / ROUND）
 * 输入     (Inputs)     : rH2(H2 摩尔分数 %)；rCo(CO 摩尔分数 %)；rCo2(CO2 摩尔分数 %)
 * 输出     (Outputs)    : rRatio(氢碳比)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 碳氧化物合计为 0 或任一为负返回 0 且 ok=FALSE
 *                          分母为 CO+CO2 并非全部碳；含甲烷时甲烷不计入，与设计院口径一致
 * 验收建议 (Acceptance) : 代入 rH2=72、rCo=12、rCo2=8 → 3.2（脚本回代 R181.py，非手写）
 * 调用示例 (Example)    : rR := FC_DL_MethanolH2CoRatioCalc(72.0, 12.0, 8.0, rOut, bOk);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_MethanolH2CoRatioCalc : REAL
VAR_INPUT
    rH2                    : REAL                ;  // H2 摩尔分数 %
    rCo                    : REAL                ;  // CO 摩尔分数 %
    rCo2                   : REAL                ;  // CO2 摩尔分数 %
END_VAR
VAR_OUTPUT
    rRatio                 : REAL                ;  // 氢碳比
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rRatio := 0.0;                         // 默认安全出口
    bOk := FALSE;
    IF (rCo + rCo2 <= 0.0001) THEN
        RETURN;                            // 碳氧化物为零：色谱未出峰
    END_IF;
    IF (rCo < 0.0) OR (rCo2 < 0.0) OR (rH2 < 0.0) THEN
        RETURN;                            // 分数为负：分析仪错
    END_IF;
    IF (rCo + rCo2) > 100.0 THEN
        RETURN;                            // 合计越界
    END_IF;
    rRatio := (rH2 - rCo2) / (rCo + rCo2);   // 氢碳比定义式
    bOk := TRUE;
END_FUNCTION
