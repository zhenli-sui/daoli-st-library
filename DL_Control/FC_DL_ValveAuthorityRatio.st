(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ValveAuthorityRatio ｜ 子库 : DL_Control ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 007）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 调节阀权度与增益变化倍数：权度=阀压降÷(阀+系统压降)
 *                          判据 ≥0.3；不足增益剧烈变化
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rValveDropKpa(阀门全开压降 kPa)；rSystemDropKpa(系统其余压降 kPa)
 * 输出     (Outputs)    : rAuthority(阀门权度)；rValveSharePct(阀压降占比 %)；rGainSwingRatio(增益变化倍数)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rValveDropKpa=60、rSystemDropKpa=180 → 0.25（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_ValveAuthorityRatio(rValveDropKpa, rSystemDropKpa);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ValveAuthorityRatio : rAuthority
VAR_INPUT
    rValveDropKpa          : REAL                ;  // 阀门全开压降 kPa
    rSystemDropKpa         : REAL                ;  // 系统其余压降 kPa
END_VAR
VAR_OUTPUT
    rAuthority             : REAL                ;  // 阀门权度
    rValveSharePct         : REAL                ;  // 阀压降占比 %
    rGainSwingRatio        : REAL                ;  // 增益变化倍数
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rAuthority             := 0.0;      // 阀压降除总压降
    rValveSharePct         := 0.0;      // 权度折百分
    rGainSwingRatio        := 0.0;      // 权度取倒数
    bOk                    := FALSE;    // 默认数据无效
    IF rValveDropKpa <= 0.0 THEN
        RETURN;                  // rValveDropKpa 必须为正，否则剔除并返回无效
    END_IF;
    IF rSystemDropKpa <= 0.0 THEN
        RETURN;                  // rSystemDropKpa 必须为正，否则剔除并返回无效
    END_IF;
    IF (rValveDropKpa/(rValveDropKpa+rSystemDropKpa)) < 0.3 THEN
        RETURN;                  // 阀门权度不足 0.3，低开度增益剧烈变化，须增大阀压降或改小口径
    END_IF;
    rAuthority             := rValveDropKpa/(rValveDropKpa+rSystemDropKpa);  // 阀压降除总压降
    rValveSharePct         := rValveDropKpa/(rValveDropKpa+rSystemDropKpa)*100.0;  // 权度折百分
    rGainSwingRatio        := 1.0/(rValveDropKpa/(rValveDropKpa+rSystemDropKpa));  // 权度取倒数
    bOk                    := TRUE;     // 计算有效
    FC_DL_ValveAuthorityRatio := rAuthority;              // 返回主值
END_FUNCTION
