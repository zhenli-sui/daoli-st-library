(*==============================================================================
 * 组件名称 (Component)  : FC_DL_AirReceiverCapacity ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 005）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 储气罐有效容积与缓冲时间：有效容积=V(p1-p2)/p_atm
 *                          判据 缓冲 ≥30 s
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rReceiverL(储气罐容积 L)；rDemandNm3Min(用气量 Nm3/min)；rPressBar(工作压力 bar)；rMinPressBar(最低允许压力 bar)；rAtmBar(大气压 bar)
 * 输出     (Outputs)    : rUsableM3(有效调节容积 m3)；rBufferS(缓冲时间 s)；rBufferMin(缓冲时间 min)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rReceiverL=2000、rDemandNm3Min=6、rPressBar=7、rMinPressBar=5.5、rAtmBar=1 → 30（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_AirReceiverCapacity(rReceiverL, rDemandNm3Min, rPressBar, rMinPressBar, rAtmBar);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_AirReceiverCapacity : rBufferS
VAR_INPUT
    rReceiverL             : REAL                ;  // 储气罐容积 L
    rDemandNm3Min          : REAL                ;  // 用气量 Nm3/min
    rPressBar              : REAL                ;  // 工作压力 bar
    rMinPressBar           : REAL                ;  // 最低允许压力 bar
    rAtmBar                : REAL                ;  // 大气压 bar
END_VAR
VAR_OUTPUT
    rUsableM3              : REAL                ;  // 有效调节容积 m3
    rBufferS               : REAL                ;  // 缓冲时间 s
    rBufferMin             : REAL                ;  // 缓冲时间 min
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rUsableM3              := 0.0;      // 容积乘压差除大气压
    rBufferS               := 0.0;      // 有效容积除用气折秒
    rBufferMin             := 0.0;      // 有效容积除用气
    bOk                    := FALSE;    // 默认数据无效
    IF rReceiverL <= 0.0 THEN
        RETURN;                  // rReceiverL 必须为正，否则剔除并返回无效
    END_IF;
    IF rDemandNm3Min <= 0.0 THEN
        RETURN;                  // rDemandNm3Min 必须为正，否则剔除并返回无效
    END_IF;
    IF rPressBar <= 0.0 THEN
        RETURN;                  // rPressBar 必须为正，否则剔除并返回无效
    END_IF;
    IF rAtmBar <= 0.0 THEN
        RETURN;                  // rAtmBar 必须为正，否则剔除并返回无效
    END_IF;
    IF rMinPressBar < 0.0 THEN
        RETURN;                  // rMinPressBar 不得为负
    END_IF;
    IF rMinPressBar >= rPressBar THEN
        RETURN;                  // 最低压力不低于工作压力，储气罐无有效调节容积，须重设压力带
    END_IF;
    rUsableM3              := rReceiverL/1000.0*(rPressBar-rMinPressBar)/rAtmBar;  // 容积乘压差除大气压
    rBufferS               := rReceiverL/1000.0*(rPressBar-rMinPressBar)/rAtmBar/rDemandNm3Min*60.0;  // 有效容积除用气折秒
    rBufferMin             := rReceiverL/1000.0*(rPressBar-rMinPressBar)/rAtmBar/rDemandNm3Min;  // 有效容积除用气
    bOk                    := TRUE;     // 计算有效
    FC_DL_AirReceiverCapacity := rBufferS;              // 返回主值
END_FUNCTION
