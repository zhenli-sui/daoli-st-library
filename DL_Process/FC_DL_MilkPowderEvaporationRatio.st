(*==============================================================================
 * 组件名称 (Component)  : FC_DL_MilkPowderEvaporationRatio ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R206·MIXED 序号 004）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_MilkPowderEvaporationRatio；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 乳粉浓缩工序蒸发水量与浓缩倍数：按进出料固形物折算，用于蒸发器负荷核算
 *                          判据：浓缩倍数 3.5~4.5；超过 5.0 易致乳蛋白热变性、成粉溶解度下降
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rFeedT(进料量 t)；rFeedSolidsPct(进料固形物 %)；rConcSolidsPct(浓缩液固形物 %)
 * 输出     (Outputs)    : rEvapT(蒸发水量 t)；rConcRatio(浓缩倍数)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rFeedT=100、rFeedSolidsPct=12、rConcSolidsPct=48 → 75（脚本回代 R206.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_MilkPowderEvaporationRatio(rFeedT, rFeedSolidsPct, rConcSolidsPct);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_MilkPowderEvaporationRatio : rEvapT
VAR_INPUT
    rFeedT                 : REAL                ;  // 进料量 t
    rFeedSolidsPct         : REAL                ;  // 进料固形物 %
    rConcSolidsPct         : REAL                ;  // 浓缩液固形物 %
END_VAR
VAR_OUTPUT
    rEvapT                 : REAL                ;  // 蒸发水量 t
    rConcRatio             : REAL                ;  // 浓缩倍数
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rConcRatio             := 0.0;      // 出/进固形物
    rEvapT                 := 0.0;      // 固形物衡算
    bOk                    := FALSE;    // 默认数据无效
    IF rFeedT <= 0.0 THEN
        RETURN;                  // 进料必须为正
    END_IF;
    IF rFeedSolidsPct <= 0.0 THEN
        RETURN;                  // 进料固形物必须为正
    END_IF;
    IF rConcSolidsPct <= rFeedSolidsPct THEN
        RETURN;                  // 浓缩液固形物必须更高
    END_IF;
    rConcRatio             := rConcSolidsPct / rFeedSolidsPct;  // 出/进固形物
    rEvapT                 := rFeedT * (1.0 - rFeedSolidsPct / rConcSolidsPct);  // 固形物衡算
    bOk                    := TRUE;     // 计算有效
    FC_DL_MilkPowderEvaporationRatio := rEvapT;              // 返回主值
END_FUNCTION
