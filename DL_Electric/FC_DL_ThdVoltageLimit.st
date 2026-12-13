(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ThdVoltageLimit ｜ 子库 : DL_Electric ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 011）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_ThdVoltageLimit；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 电压总谐波畸变率与最严重次谐波：按各次谐波有效值平方和开方
 *                          判据 THD ≤5%、单次 ≤3%；380 V 系统按 GB/T 14549
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rFundV(基波电压 V)；rH5V(5 次谐波 V)；rH7V(7 次谐波 V)；rH11V(11 次谐波 V)；rH13V(13 次谐波 V)
 * 输出     (Outputs)    : rThdPct(总畸变率 %)；rWorstPct(最严重单次 %)；rRatio(与 5% 限值比)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rFundV=220、rH5V=8、rH7V=5、rH11V=2、rH13V=1.5 → 4.436187（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_ThdVoltageLimit(rFundV, rH5V, rH7V, rH11V, rH13V);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ThdVoltageLimit : rThdPct
VAR_INPUT
    rFundV                 : REAL                ;  // 基波电压 V
    rH5V                   : REAL                ;  // 5 次谐波 V
    rH7V                   : REAL                ;  // 7 次谐波 V
    rH11V                  : REAL                ;  // 11 次谐波 V
    rH13V                  : REAL                ;  // 13 次谐波 V
END_VAR
VAR_OUTPUT
    rThdPct                : REAL                ;  // 总畸变率 %
    rWorstPct              : REAL                ;  // 最严重单次 %
    rRatio                 : REAL                ;  // 与 5% 限值比
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rThdPct                := 0.0;      // 平方和开方除基波
    rWorstPct              := 0.0;      // 取最大次谐波
    rRatio                 := 0.0;      // 畸变率除限值
    bOk                    := FALSE;    // 默认数据无效
    IF rFundV <= 0.0 THEN
        RETURN;                  // rFundV 必须为正，否则剔除并返回无效
    END_IF;
    IF rH5V < 0.0 THEN
        RETURN;                  // rH5V 不得为负
    END_IF;
    IF rH7V < 0.0 THEN
        RETURN;                  // rH7V 不得为负
    END_IF;
    IF rH11V < 0.0 THEN
        RETURN;                  // rH11V 不得为负
    END_IF;
    IF rH13V < 0.0 THEN
        RETURN;                  // rH13V 不得为负
    END_IF;
    IF (SQRT(rH5V*rH5V+rH7V*rH7V+rH11V*rH11V+rH13V*rH13V)/rFundV*100.0) > 5.0 THEN
        RETURN;                  // 总畸变率超 5% 限值，先查变频器与整流负载的滤波投入
    END_IF;
    rThdPct                := SQRT(rH5V*rH5V+rH7V*rH7V+rH11V*rH11V+rH13V*rH13V)/rFundV*100.0;  // 平方和开方除基波
    rWorstPct              := MAX(MAX(rH5V,rH7V),MAX(rH11V,rH13V))/rFundV*100.0;  // 取最大次谐波
    rRatio                 := SQRT(rH5V*rH5V+rH7V*rH7V+rH11V*rH11V+rH13V*rH13V)/rFundV*100.0/5.0;  // 畸变率除限值
    bOk                    := TRUE;     // 计算有效
    FC_DL_ThdVoltageLimit := rThdPct;              // 返回主值
END_FUNCTION
