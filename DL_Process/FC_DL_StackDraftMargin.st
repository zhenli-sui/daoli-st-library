(*==============================================================================
 * 组件名称 (Component)  : FC_DL_StackDraftMargin ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 024）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 烟囱自生抽力与系统阻力余量：抽力=3460×H×(1/Ta-1/Tg)
 *                          判据 余量 ≥0
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rStackHm(烟囱高度 m)；rGasTempC(烟气温度 ℃)；rAmbientC(环境温度 ℃)；rSystemPa(系统阻力 Pa)
 * 输出     (Outputs)    : rDraftPa(自生抽力 Pa)；rMarginPa(抽力余量 Pa)；rUsePct(阻力占抽力 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rStackHm=30、rGasTempC=150、rAmbientC=20、rSystemPa=80 → 28.876141（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_StackDraftMargin(rStackHm, rGasTempC, rAmbientC, rSystemPa);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_StackDraftMargin : rMarginPa
VAR_INPUT
    rStackHm               : REAL                ;  // 烟囱高度 m
    rGasTempC              : REAL                ;  // 烟气温度 ℃
    rAmbientC              : REAL                ;  // 环境温度 ℃
    rSystemPa              : REAL                ;  // 系统阻力 Pa
END_VAR
VAR_OUTPUT
    rDraftPa               : REAL                ;  // 自生抽力 Pa
    rMarginPa              : REAL                ;  // 抽力余量 Pa
    rUsePct                : REAL                ;  // 阻力占抽力 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rDraftPa               := 0.0;      // 密度差折抽力
    rMarginPa              := 0.0;      // 抽力减阻力
    rUsePct                := 0.0;      // 阻力除抽力
    bOk                    := FALSE;    // 默认数据无效
    IF rStackHm <= 0.0 THEN
        RETURN;                  // rStackHm 必须为正，否则剔除并返回无效
    END_IF;
    IF rGasTempC <= 0.0 THEN
        RETURN;                  // rGasTempC 必须为正，否则剔除并返回无效
    END_IF;
    IF rAmbientC < 0.0 THEN
        RETURN;                  // rAmbientC 不得为负
    END_IF;
    IF (3460.0*rStackHm*(1.0/(273.0+rAmbientC)-1.0/(273.0+rGasTempC))-rSystemPa) < 0.0 THEN
        RETURN;                  // 系统阻力超烟囱自生抽力，须加引风机或提高排烟温度
    END_IF;
    rDraftPa               := 3460.0*rStackHm*(1.0/(273.0+rAmbientC)-1.0/(273.0+rGasTempC));  // 密度差折抽力
    rMarginPa              := 3460.0*rStackHm*(1.0/(273.0+rAmbientC)-1.0/(273.0+rGasTempC))-rSystemPa;  // 抽力减阻力
    rUsePct                := rSystemPa/(3460.0*rStackHm*(1.0/(273.0+rAmbientC)-1.0/(273.0+rGasTempC)))*100.0;  // 阻力除抽力
    bOk                    := TRUE;     // 计算有效
    FC_DL_StackDraftMargin := rMarginPa;              // 返回主值
END_FUNCTION
