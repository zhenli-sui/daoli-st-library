(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PointToSegmentDist2D
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_MathData
 * 功能 (Function)       : 点到“线段”（非无限直线）的最短距离 + 最近点，用于安全区距离
 *                         判定、轮廓偏差评估
 * 溯源 (Origin)         : 原创实现（clean-room）
 * 参考 (Reference)      : 公开公式 point-to-segment distance（投影参数 t 钳位到 [0,1]
 *                         的标准做法）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS / TwinCAT / 汇川 —— 纯 LREAL 运算
 * 接口约定 (Contract)   : 退化线段（两端点重合）返回点距，t 记 0；不产生除零
 * 轮次 (Round)          : C-PORT-R120 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference（R121-MAINT · 由 VAR_INPUT/VAR_OUTPUT/VAR_IN_OUT 真实声明逐行派生，
// 类型与方向为源码原文，非推测；描述取原声明内联注释，原文无注释者标注「原文无注」）
// 功能 / function: 点到“线段”（非无限直线）的最短距离 + 最近点，用于安全区距离
// [RET  ] <return>           : LREAL
// 调用示例 / usage:  FC_DL_PointToSegmentDist2D();
// 扫描周期 / scan:  FUNCTION 无内部状态，可在任意扫描按需调用，不跨周期保持
// 运行环境 / env:  IEC 61131-3 标准 ST；第三方平台（CODESYS / TwinCAT / 汇川）移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本表仅静态派生，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_PointToSegmentDist2D : LREAL
VAR_INPUT
    px, py : LREAL;      (* 待测点 *)
    ax, ay : LREAL;      (* 线段端点 A *)
    eX, eY : LREAL;      (* 线段端点 B（命名避开 BY 保留字） *)
END_VAR
VAR_OUTPUT
    tOut   : LREAL;      (* 投影参数 0..1 *)
    qx, qy : LREAL;      (* 最近点 *)
END_VAR
VAR
    dx, dy   : LREAL;
    len2     : LREAL;
    t        : LREAL;
END_VAR

dx := eX - ax;
dy := eY - ay;
len2 := dx * dx + dy * dy;

IF len2 <= 1.0E-18 THEN
    t := 0.0;
ELSE
    t := ((px - ax) * dx + (py - ay) * dy) / len2;
    IF t < 0.0 THEN
        t := 0.0;
    ELSIF t > 1.0 THEN
        t := 1.0;
    END_IF;
END_IF;

qx := ax + t * dx;
qy := ay + t * dy;
tOut := t;
FC_DL_PointToSegmentDist2D := SQRT((px - qx) * (px - qx) + (py - qy) * (py - qy));
END_FUNCTION
