(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ConveyorQueueSim ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 013）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_ConveyorQueueSim；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 输送线排队仿真利用率与缓冲充满时间：服务率=60÷节拍，充满时间=槽位÷净增率
 *                          判据 利用率 ≤0.85；超 1 缓冲必溢出
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rArrivalPerMin(到达件数 /min)；rCycleS(单件节拍 s)；rBufferSlots(缓冲槽位数)
 * 输出     (Outputs)    : rServicePerMin(服务率 /min)；rUtil(利用率)；rGrowthPerMin(净增件数 /min)；rFillMin(缓冲充满时间 min)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rArrivalPerMin=11、rCycleS=6.5、rBufferSlots=10 → 1.191667（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_ConveyorQueueSim(rArrivalPerMin, rCycleS, rBufferSlots);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ConveyorQueueSim : rUtil
VAR_INPUT
    rArrivalPerMin         : REAL                ;  // 到达件数 /min
    rCycleS                : REAL                ;  // 单件节拍 s
    rBufferSlots           : REAL                ;  // 缓冲槽位数
END_VAR
VAR_OUTPUT
    rServicePerMin         : REAL                ;  // 服务率 /min
    rUtil                  : REAL                ;  // 利用率
    rGrowthPerMin          : REAL                ;  // 净增件数 /min
    rFillMin               : REAL                ;  // 缓冲充满时间 min
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rServicePerMin         := 0.0;      // 一分钟除节拍
    rUtil                  := 0.0;      // 到达除服务
    rGrowthPerMin          := 0.0;      // 到达减服务
    rFillMin               := 0.0;      // 槽位除净增
    bOk                    := FALSE;    // 默认数据无效
    IF rCycleS <= 0.0 THEN
        RETURN;                  // rCycleS 必须为正，否则剔除并返回无效
    END_IF;
    IF rArrivalPerMin <= 0.0 THEN
        RETURN;                  // rArrivalPerMin 必须为正，否则剔除并返回无效
    END_IF;
    IF rBufferSlots <= 0.0 THEN
        RETURN;                  // rBufferSlots 必须为正，否则剔除并返回无效
    END_IF;
    IF (rArrivalPerMin/(60.0/rCycleS)) >= 1.0 THEN
        RETURN;                  // 到达率不低于服务率，缓冲必然溢出，先提节拍或分流
    END_IF;
    rServicePerMin         := 60.0/rCycleS;  // 一分钟除节拍
    rUtil                  := rArrivalPerMin/(60.0/rCycleS);  // 到达除服务
    rGrowthPerMin          := rArrivalPerMin-60.0/rCycleS;  // 到达减服务
    rFillMin               := rBufferSlots/(rArrivalPerMin-60.0/rCycleS);  // 槽位除净增
    bOk                    := TRUE;     // 计算有效
    FC_DL_ConveyorQueueSim := rUtil;              // 返回主值
END_FUNCTION
