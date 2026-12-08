(*==============================================================================
 * 组件名称 (Component)  : FC_DL_LogTrailerAxleLoadChk
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用组件
 * 功能 (Function)       :
 *   挂车轴荷分配校验（按货载重心位置）。
 *   已知轴距与重心距前轴距离，按杠杆原理分配前后轴荷。
 *   限值：单轴一般 ≤ 10 t，双联轴 ≤ 18 t；超载会被路政拦截并加剧轮胎偏磨。
 *   输出前后轴荷与超载方向，供装车顺序优化（重货靠中间）。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 GB 1589 道路车辆外廓尺寸轴荷及质量限值与杠杆法轴荷分配
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/UINT/UDINT/DWORD/BYTE
 * 接口约定 (Contract)   : 总重 1..60 t；轴距 2..12 m；重心距 0..轴距；单轴限 1..15 t
 * 轮次 (Round)          : MIXED-R162 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] rGrossT            : REAL   ｜ 货载总重 t
// [IN  ] rWheelbaseM        : REAL   ｜ 轴距 m
// [IN  ] rCgFromFrontM      : REAL   ｜ 重心距前轴 m
// [IN  ] rAxleLimitT        : REAL   ｜ 单轴限值 t
// [OUT ] rFrontT            : REAL   ｜ 前轴荷 t
// [OUT ] rRearT             : REAL   ｜ 后轴荷 t
// [OUT ] rMaxAxleT          : REAL   ｜ 最大轴荷 t
// [OUT ] bOverload          : BOOL   ｜ 超轴限
// [OUT ] bOk                : BOOL   ｜ 参数合法
// 计算口径 / formula: rear = gross*cg/wb；front = gross-rear；over = max(front,rear) > limit
// 调用示例 / usage:
//   bOk := FC_DL_LogTrailerAxleLoadChk(...);  // 输入按现场赋值，结果从 VAR_OUTPUT 读取
// 扫描周期 / scan:  每批次/每工单调用一次；纯函数，无内部状态
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_LogTrailerAxleLoadChk : BOOL
VAR_INPUT
    rGrossT        : REAL   ;  // 货载总重 t
    rWheelbaseM    : REAL   ;  // 轴距 m
    rCgFromFrontM  : REAL   ;  // 重心距前轴 m
    rAxleLimitT    : REAL   ;  // 单轴限值 t

END_VAR
VAR_OUTPUT
    rFrontT        : REAL   ;  // 前轴荷 t
    rRearT         : REAL   ;  // 后轴荷 t
    rMaxAxleT      : REAL   ;  // 最大轴荷 t
    bOverload      : BOOL   ;  // 超轴限
    bOk            : BOOL   ;  // 参数合法

END_VAR
VAR
    rRatio         : REAL   ;  // 重心位置比
END_VAR
VAR CONSTANT
    DL_MIN_GROSS         : REAL   := 1.0        ;  // 总重下限 t
    DL_MAX_GROSS         : REAL   := 60.0       ;  // 总重上限 t

END_VAR
    bOk := FALSE;
    bOverload := FALSE;
    rFrontT := 0.0;
    rRearT := 0.0;
    rMaxAxleT := 0.0;

    IF (rGrossT < DL_MIN_GROSS) OR (rGrossT > DL_MAX_GROSS) THEN
        RETURN;
    END_IF;
    IF (rWheelbaseM < 2.0) OR (rWheelbaseM > 12.0) THEN
        RETURN;
    END_IF;

    // 重心必须落在轴距范围内，否则杠杆法无意义（货载悬出车外）
    IF (rCgFromFrontM < 0.0) OR (rCgFromFrontM > rWheelbaseM) THEN
        RETURN;
    END_IF;
    IF (rAxleLimitT < 1.0) OR (rAxleLimitT > 15.0) THEN
        RETURN;
    END_IF;

    rRatio := rCgFromFrontM / rWheelbaseM;

    // 杠杆法：重心越靠后，后轴分担越多
    rRearT := rGrossT * rRatio;
    rFrontT := rGrossT - rRearT;

    // 取较大轴荷与限值比较
    rMaxAxleT := rFrontT;
    IF rRearT > rMaxAxleT THEN
        rMaxAxleT := rRearT;
    END_IF;

    IF rMaxAxleT > rAxleLimitT THEN
        bOverload := TRUE;
    END_IF;

    bOk := TRUE;
    FC_DL_LogTrailerAxleLoadChk := bOk;
END_FUNCTION
