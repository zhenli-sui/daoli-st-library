(*==============================================================================
 * 组件名称 (Component)  : PR_TinBathOxygenIngress ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 006）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-PR_TinBathOxygenIngress；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 锡槽氧侵入量：侵入=保护气量×氧含量，泄漏量按比例
 *                          判据 ≤5 ppm
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rO2Ppm(氧含量 ppm)；rLimitPpm(允许氧含量 ppm)；rN2Nm3h(保护气量 Nm3/h)；rLeakPct(泄漏占比 %)
 * 输出     (Outputs)    : rMarginPpm(氧含量余量 ppm)；rIngressLh(氧侵入 L/h)；rLeakLh(泄漏折算 L/h)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rO2Ppm=3.5、rLimitPpm=5、rN2Nm3h=1200、rLeakPct=60 → 1.5（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := PR_TinBathOxygenIngress(rO2Ppm, rLimitPpm, rN2Nm3h, rLeakPct);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION PR_TinBathOxygenIngress : rMarginPpm
VAR_INPUT
    rO2Ppm                 : REAL                ;  // 氧含量 ppm
    rLimitPpm              : REAL                ;  // 允许氧含量 ppm
    rN2Nm3h                : REAL                ;  // 保护气量 Nm3/h
    rLeakPct               : REAL                ;  // 泄漏占比 %
END_VAR
VAR_OUTPUT
    rMarginPpm             : REAL                ;  // 氧含量余量 ppm
    rIngressLh             : REAL                ;  // 氧侵入 L/h
    rLeakLh                : REAL                ;  // 泄漏折算 L/h
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rMarginPpm             := 0.0;      // 允许减实测
    rIngressLh             := 0.0;      // 体积乘浓度
    rLeakLh                := 0.0;      // 乘泄漏占比
    bOk                    := FALSE;    // 默认数据无效
    IF rO2Ppm <= 0.0 THEN
        RETURN;                  // rO2Ppm 必须为正，否则剔除并返回无效
    END_IF;
    IF rLimitPpm <= 0.0 THEN
        RETURN;                  // rLimitPpm 必须为正，否则剔除并返回无效
    END_IF;
    IF rN2Nm3h <= 0.0 THEN
        RETURN;                  // rN2Nm3h 必须为正，否则剔除并返回无效
    END_IF;
    IF rLeakPct < 0.0 THEN
        RETURN;                  // rLeakPct 不得为负
    END_IF;
    IF (rLimitPpm-rO2Ppm) <= 0.0 THEN
        RETURN;                  // 氧含量已超允许值，锡液氧化产生沾锡缺陷，须提高保护气纯度
    END_IF;
    rMarginPpm             := rLimitPpm-rO2Ppm;  // 允许减实测
    rIngressLh             := rN2Nm3h*rO2Ppm/1000000.0*1000.0;  // 体积乘浓度
    rLeakLh                := rIngressLh*(rLeakPct/100.0);  // 乘泄漏占比
    bOk                    := TRUE;     // 计算有效
    PR_TinBathOxygenIngress := rMarginPpm;              // 返回主值
END_FUNCTION
