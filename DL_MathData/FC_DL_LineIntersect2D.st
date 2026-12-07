(*==============================================================================
 * 组件名称 (Component)  : FC_DL_LineIntersect2D
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_MathData
 * 功能 (Function)       : 两条二维直线（由各两点定义）求交点，用于视觉引导对位、
 *                         机器人路径交叉判定
 * 溯源 (Origin)         : 原创实现（clean-room）
 * 参考 (Reference)      : 公开数学公式 参数式直线交点（克莱姆法则二维特例，解析几何
 *                         标准求解）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS / TwinCAT / 汇川 —— 纯 LREAL 运算，无平台依赖
 * 接口约定 (Contract)   : 平行判定用相对容差 |den| < fEps·(|d1|·|d2|+1)（绝对容差对
 *                         大坐标会误判平行）；bHit=FALSE 时交点输出原值不更新
 * 轮次 (Round)          : C-PORT-R120 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference（R121-MAINT · 由 VAR_INPUT/VAR_OUTPUT/VAR_IN_OUT 真实声明逐行派生，
// 类型与方向为源码原文，非推测；描述取原声明内联注释，原文无注释者标注「原文无注」）
// 功能 / function: 两条二维直线（由各两点定义）求交点，用于视觉引导对位、
// [IN   ] x2                 : LREAL ｜ 原文无注
// [IN   ] y2                 : LREAL ｜ 原文无注
// [IN   ] x4                 : LREAL ｜ 原文无注
// [IN   ] y4                 : LREAL ｜ 原文无注
// [OUT  ] xOut               : LREAL ｜ 原文无注
// [OUT  ] yOut               : LREAL ｜ 原文无注
// [OUT  ] bHit               : BOOL ｜ 原文无注
// [RET  ] <return>           : BOOL
// 注：上游未提供逐参注释，本表按声明顺序给出名称·类型·方向，解释以依据文档为准
// 调用示例 / usage:  r := FC_DL_LineIntersect2D(x2 := 1.0, y2 := 1.0, x4 := 1.0, y4 := 1.0, xOut := 1.0, yOut := 1.0);
// 扫描周期 / scan:  FUNCTION 无内部状态，可在任意扫描按需调用，不跨周期保持
// 运行环境 / env:  IEC 61131-3 标准 ST；第三方平台（CODESYS / TwinCAT / 汇川）移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本表仅静态派生，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_LineIntersect2D : BOOL
VAR_INPUT
    x1, y1 : LREAL;      (* 直线 1 上两点 *)
    x2, y2 : LREAL;
    x3, y3 : LREAL;      (* 直线 2 上两点 *)
    x4, y4 : LREAL;
    fEps   : LREAL;      (* 平行判定相对容差，典型 1.0E-9 *)
END_VAR
VAR_OUTPUT
    xOut   : LREAL;
    yOut   : LREAL;
    bHit   : BOOL;
    bPar   : BOOL;       (* TRUE = 判定为平行/共线 *)
END_VAR
VAR
    dx1, dy1 : LREAL;
    dx2, dy2 : LREAL;
    den      : LREAL;
    t        : LREAL;
    fScale   : LREAL;
END_VAR

bHit := FALSE;
bPar := FALSE;
dx1 := x2 - x1;
dy1 := y2 - y1;
dx2 := x4 - x3;
dy2 := y4 - y3;

den := dx1 * dy2 - dy1 * dx2;
fScale := SQRT((dx1 * dx1 + dy1 * dy1) * (dx2 * dx2 + dy2 * dy2)) + 1.0;

IF ABS(den) <= fEps * fScale THEN
    bPar := TRUE;
ELSE
    t := ((x3 - x1) * dy2 - (y3 - y1) * dx2) / den;
    xOut := x1 + t * dx1;
    yOut := y1 + t * dy1;
    bHit := TRUE;
END_IF;

FC_DL_LineIntersect2D := bHit;
END_FUNCTION
