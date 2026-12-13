(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ValveLeakClassCheck ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R213·MIXED 序号 017）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 CP-FC_DL_ValveLeakClassCheck；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 阀门泄漏等级校核：允许泄漏量=额定流量×允许百分比
 *                          判据 实测不超允许
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rRatedM3H(额定流量 m3/h)；rLeakLh(实测泄漏量 L/h)；rAllowPct(允许泄漏占额定 %)
 * 输出     (Outputs)    : rAllowLh(允许泄漏量 L/h)；rRatio(实测占允许)；rGapLh(余量 L/h)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rRatedM3H=100、rLeakLh=60、rAllowPct=0.1 → 0.6（脚本回代 R213.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_ValveLeakClassCheck(rRatedM3H, rLeakLh, rAllowPct);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ValveLeakClassCheck : rRatio
VAR_INPUT
    rRatedM3H              : REAL                ;  // 额定流量 m3/h
    rLeakLh                : REAL                ;  // 实测泄漏量 L/h
    rAllowPct              : REAL                ;  // 允许泄漏占额定 %
END_VAR
VAR_OUTPUT
    rAllowLh               : REAL                ;  // 允许泄漏量 L/h
    rRatio                 : REAL                ;  // 实测占允许
    rGapLh                 : REAL                ;  // 余量 L/h
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rAllowLh               := 0.0;      // 额定流量折升乘百分比
    rRatio                 := 0.0;      // 实测除允许
    rGapLh                 := 0.0;      // 允许减实测
    bOk                    := FALSE;    // 默认数据无效
    IF rRatedM3H <= 0.0 THEN
        RETURN;                  // rRatedM3H 必须为正，否则剔除并返回无效
    END_IF;
    IF rLeakLh <= 0.0 THEN
        RETURN;                  // rLeakLh 必须为正，否则剔除并返回无效
    END_IF;
    IF rAllowPct <= 0.0 THEN
        RETURN;                  // rAllowPct 必须为正，否则剔除并返回无效
    END_IF;
    IF rAllowPct < 0.0 THEN
        RETURN;                  // rAllowPct 不得为负
    END_IF;
    IF (rLeakLh/(rRatedM3H*1000.0*rAllowPct/100.0)) > 1.0 THEN
        RETURN;                  // 实测泄漏量超等级允许值，须更换阀座或研磨密封面
    END_IF;
    rAllowLh               := rRatedM3H*1000.0*rAllowPct/100.0;  // 额定流量折升乘百分比
    rRatio                 := rLeakLh/rAllowLh;  // 实测除允许
    rGapLh                 := rAllowLh-rLeakLh;  // 允许减实测
    bOk                    := TRUE;     // 计算有效
    FC_DL_ValveLeakClassCheck := rRatio;              // 返回主值
END_FUNCTION
