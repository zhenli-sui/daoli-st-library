(*==============================================================================
 * 组件名称 (Component)  : FC_DL_FoodMetalApertureSizingCalc
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用组件
 * 功能 (Function)       :
 *   食品金检机开口尺寸与最小可检球径选型。
 *   开口高度决定产品效应大小，产品效应越大可检球径越大——
 *   按经验关系：可检球径 ≈ 开口高度的 1/40 + 产品效应附加量。
 *   输出可检球径与是否满足客户规格（通常 Fe 1.5 / Non-Fe 2.0 / SUS 2.5 mm）。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据食品金属检测机开口-灵敏度经验关系与 HACCP 金属异物控制规格惯例
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/UINT/UDINT/DWORD/BYTE
 * 接口约定 (Contract)   : 开口高 30..400 mm；产品效应 0..3 mm；要求球径 0.5..5 mm
 * 轮次 (Round)          : MIXED-R162 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] rApertureMm        : REAL   ｜ 检测开口高度 mm
// [IN  ] rProductEffectMm   : REAL   ｜ 产品效应等效 mm
// [IN  ] rReqFeMm           : REAL   ｜ 要求铁球径 mm
// [OUT ] rDetectFeMm        : REAL   ｜ 可检铁球径 mm
// [OUT ] rMarginMm          : REAL   ｜ 相对要求的余量 mm
// [OUT ] bPass              : BOOL   ｜ 满足规格
// [OUT ] bOk                : BOOL   ｜ 参数合法
// 计算口径 / formula: detect = aperture/40 + product_effect；pass = detect <= req
// 调用示例 / usage:
//   bOk := FC_DL_FoodMetalApertureSizingCalc(...);  // 输入按现场赋值，结果从 VAR_OUTPUT 读取
// 扫描周期 / scan:  每批次/每工单调用一次；纯函数，无内部状态
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_FoodMetalApertureSizingCalc : BOOL
VAR_INPUT
    rApertureMm    : REAL   ;  // 检测开口高度 mm
    rProductEffectMm : REAL   ;  // 产品效应等效 mm
    rReqFeMm       : REAL   ;  // 要求铁球径 mm

END_VAR
VAR_OUTPUT
    rDetectFeMm    : REAL   ;  // 可检铁球径 mm
    rMarginMm      : REAL   ;  // 相对要求的余量 mm
    bPass          : BOOL   ;  // 满足规格
    bOk            : BOOL   ;  // 参数合法

END_VAR
VAR
    rBase          : REAL   ;  // 开口决定的基准可检径
END_VAR
VAR CONSTANT
    DL_APERTURE_DIV      : REAL   := 40.0       ;  // 开口/球径经验比
    DL_MIN_APERTURE      : REAL   := 30.0       ;  // 开口下限 mm
    DL_MAX_APERTURE      : REAL   := 400.0      ;  // 开口上限 mm

END_VAR
    bOk := FALSE;
    rDetectFeMm := 0.0;
    rMarginMm := 0.0;
    bPass := FALSE;

    IF (rApertureMm < DL_MIN_APERTURE) OR (rApertureMm > DL_MAX_APERTURE) THEN
        RETURN;
    END_IF;
    IF (rProductEffectMm < 0.0) OR (rProductEffectMm > 3.0) THEN
        RETURN;
    END_IF;
    IF (rReqFeMm < 0.5) OR (rReqFeMm > 5.0) THEN
        RETURN;
    END_IF;

    // 基准可检径由开口决定，产品效应是附加劣化量（湿品、含盐、铝箔包装会显著变大）
    rBase := rApertureMm / DL_APERTURE_DIV;
    rDetectFeMm := rBase + rProductEffectMm;

    // 余量为负说明达不到规格，需改小开口或降低产品效应（如减小包装尺寸）
    rMarginMm := rReqFeMm - rDetectFeMm;
    IF rMarginMm >= 0.0 THEN
        bPass := TRUE;
    END_IF;

    bOk := TRUE;
    FC_DL_FoodMetalApertureSizingCalc := bOk;
END_FUNCTION
