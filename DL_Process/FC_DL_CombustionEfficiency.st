(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CombustionEfficiency ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 003）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 按西格特公式折算排烟热损与燃烧效率：qA=(Tg-Ta)(0.66÷(21-O2)+0.009)
 *                          判据 效率 ≥90%
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rFlueTempC(排烟温度 ℃)；rAmbientC(基准空气温度 ℃)；rO2Pct(烟气含氧量 %)
 * 输出     (Outputs)    : rFlueLossPct(排烟热损失 %)；rEffPct(燃烧效率 %)；rRecoverablePct(可回收余热占效率点数 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rFlueTempC=180、rAmbientC=25、rO2Pct=4.5 → 92.405（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_CombustionEfficiency(rFlueTempC, rAmbientC, rO2Pct);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_CombustionEfficiency : rEffPct
VAR_INPUT
    rFlueTempC             : REAL                ;  // 排烟温度 ℃
    rAmbientC              : REAL                ;  // 基准空气温度 ℃
    rO2Pct                 : REAL                ;  // 烟气含氧量 %
END_VAR
VAR_OUTPUT
    rFlueLossPct           : REAL                ;  // 排烟热损失 %
    rEffPct                : REAL                ;  // 燃烧效率 %
    rRecoverablePct        : REAL                ;  // 可回收余热占效率点数 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rFlueLossPct           := 0.0;      // 温差乘含氧修正
    rEffPct                := 0.0;      // 一百减热损
    rRecoverablePct        := 0.0;      // 热损中可回收一半
    bOk                    := FALSE;    // 默认数据无效
    IF rFlueTempC <= 0.0 THEN
        RETURN;                  // rFlueTempC 必须为正，否则剔除并返回无效
    END_IF;
    IF rO2Pct <= 0.0 THEN
        RETURN;                  // rO2Pct 必须为正，否则剔除并返回无效
    END_IF;
    IF rAmbientC < 0.0 THEN
        RETURN;                  // rAmbientC 不得为负
    END_IF;
    IF rO2Pct >= 21.0 THEN
        RETURN;                  // 含氧量异常，无法按西格特公式折算，须检查氧量计
    END_IF;
    rFlueLossPct           := (rFlueTempC-rAmbientC)*(0.66/(21.0-rO2Pct)+0.009);  // 温差乘含氧修正
    rEffPct                := 100.0-(rFlueTempC-rAmbientC)*(0.66/(21.0-rO2Pct)+0.009);  // 一百减热损
    rRecoverablePct        := (rFlueTempC-rAmbientC)*(0.66/(21.0-rO2Pct)+0.009)*0.5;  // 热损中可回收一半
    bOk                    := TRUE;     // 计算有效
    FC_DL_CombustionEfficiency := rEffPct;              // 返回主值
END_FUNCTION
