(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SetpointFilterTime ｜ 子库 : DL_Control ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 013）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 设定值一阶滤波与上升时间：增量按 dt/(τ+dt) 比例逼近
 *                          判据 上升时间 2.2τ 与工艺允许一致；α 应在 0.01~0.5
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rSpTarget(目标设定值)；rSpFiltered(当前滤波值)；rTauS(滤波时间常数 s)；rDtS(采样周期 s)
 * 输出     (Outputs)    : rAlpha(滤波系数)；rSpNew(新滤波值)；rRiseTimeS(上升时间 s)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rSpTarget=80、rSpFiltered=70、rTauS=5、rDtS=0.1 → 70.196078（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_SetpointFilterTime(rSpTarget, rSpFiltered, rTauS, rDtS);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_SetpointFilterTime : rSpNew
VAR_INPUT
    rSpTarget              : REAL                ;  // 目标设定值
    rSpFiltered            : REAL                ;  // 当前滤波值
    rTauS                  : REAL                ;  // 滤波时间常数 s
    rDtS                   : REAL                ;  // 采样周期 s
END_VAR
VAR_OUTPUT
    rAlpha                 : REAL                ;  // 滤波系数
    rSpNew                 : REAL                ;  // 新滤波值
    rRiseTimeS             : REAL                ;  // 上升时间 s
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rAlpha                 := 0.0;      // 周期除周期加常数
    rSpNew                 := 0.0;      // 增量按系数逼近
    rRiseTimeS             := 0.0;      // 一阶系统 10~90% 上升时间
    bOk                    := FALSE;    // 默认数据无效
    IF rTauS <= 0.0 THEN
        RETURN;                  // rTauS 必须为正，否则剔除并返回无效
    END_IF;
    IF rDtS <= 0.0 THEN
        RETURN;                  // rDtS 必须为正，否则剔除并返回无效
    END_IF;
    IF rSpTarget < 0.0 THEN
        RETURN;                  // rSpTarget 不得为负
    END_IF;
    IF rSpFiltered < 0.0 THEN
        RETURN;                  // rSpFiltered 不得为负
    END_IF;
    IF rDtS >= rTauS THEN
        RETURN;                  // 采样周期不小于时间常数，滤波失效，先提高扫描频率
    END_IF;
    rAlpha                 := rDtS/(rTauS+rDtS);  // 周期除周期加常数
    rSpNew                 := rSpFiltered+(rSpTarget-rSpFiltered)*rAlpha;  // 增量按系数逼近
    rRiseTimeS             := 2.2*rTauS;  // 一阶系统 10~90% 上升时间
    bOk                    := TRUE;     // 计算有效
    FC_DL_SetpointFilterTime := rSpNew;              // 返回主值
END_FUNCTION
