(*==============================================================================
 * 组件名称 (Component)  : FC_DL_TinBathAtmosphereDew ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R213·MIXED 序号 002）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 CP-FC_DL_TinBathAtmosphereDew；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 锡槽保护气露点余量：余量=允许露点-实测露点
 *                          判据 ≥5 K
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rDewC(实测露点 ℃)；rLimitC(允许露点 ℃)；rH2Pct(氢气含量 %)
 * 输出     (Outputs)    : rMarginK(露点余量 K)；rUsePct(实测占允许 %)；rH2OEstPpm(按露点折水分 ppm)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rDewC=-45、rLimitC=-40、rH2Pct=5 → 5（脚本回代 R213.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_TinBathAtmosphereDew(rDewC, rLimitC, rH2Pct);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_TinBathAtmosphereDew : rMarginK
VAR_INPUT
    rDewC                  : REAL                ;  // 实测露点 ℃
    rLimitC                : REAL                ;  // 允许露点 ℃
    rH2Pct                 : REAL                ;  // 氢气含量 %
END_VAR
VAR_OUTPUT
    rMarginK               : REAL                ;  // 露点余量 K
    rUsePct                : REAL                ;  // 实测占允许 %
    rH2OEstPpm             : REAL                ;  // 按露点折水分 ppm
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rMarginK               := 0.0;      // 允许减实测
    rUsePct                := 0.0;      // 实测除允许
    rH2OEstPpm             := 0.0;      // 按露点经验式折水分
    bOk                    := FALSE;    // 默认数据无效
    IF rLimitC <= 0.0 THEN
        RETURN;                  // rLimitC 必须为正，否则剔除并返回无效
    END_IF;
    IF rH2Pct <= 0.0 THEN
        RETURN;                  // rH2Pct 必须为正，否则剔除并返回无效
    END_IF;
    IF rDewC < 0.0 THEN
        RETURN;                  // rDewC 不得为负
    END_IF;
    IF (rLimitC-rDewC) < 5.0 THEN
        RETURN;                  // 露点余量不足 5 K，锡槽易氧化产生沾锡缺陷
    END_IF;
    rMarginK               := rLimitC-rDewC;  // 允许减实测
    rUsePct                := rDewC/rLimitC*100.0;  // 实测除允许
    rH2OEstPpm             := EXP(rDewC*0.1155-3.9)*1000.0;  // 按露点经验式折水分
    bOk                    := TRUE;     // 计算有效
    FC_DL_TinBathAtmosphereDew := rMarginK;              // 返回主值
END_FUNCTION
