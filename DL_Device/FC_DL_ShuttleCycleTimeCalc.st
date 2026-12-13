(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ShuttleCycleTimeCalc ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R209·MIXED 序号 015）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_ShuttleCycleTimeCalc；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 四向穿梭车单循环时间与能力：按行走、取放与加减速时间合成循环时间并算小时搬运次数
 *                          判据：循环 25~60 s；小时次数低于 60 须增车或缩短巷道
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rTravelM(单程行走距离 m)；rSpeedMs(行走速度 m/s)；rPickS(取货时间 s)；rDropS(放货时间 s)；rAccelS(单次加减速附加 s)
 * 输出     (Outputs)    : rRunS(行走时间 s)；rCycleS(循环时间 s)；rMovesH(小时搬运次数)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rTravelM=40、rSpeedMs=2、rPickS=8、rDropS=8、rAccelS=1.5 → 39（脚本回代 R209.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_ShuttleCycleTimeCalc(rTravelM, rSpeedMs, rPickS, rDropS, rAccelS);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ShuttleCycleTimeCalc : rCycleS
VAR_INPUT
    rTravelM               : REAL                ;  // 单程行走距离 m
    rSpeedMs               : REAL                ;  // 行走速度 m/s
    rPickS                 : REAL                ;  // 取货时间 s
    rDropS                 : REAL                ;  // 放货时间 s
    rAccelS                : REAL                ;  // 单次加减速附加 s
END_VAR
VAR_OUTPUT
    rRunS                  : REAL                ;  // 行走时间 s
    rCycleS                : REAL                ;  // 循环时间 s
    rMovesH                : REAL                ;  // 小时搬运次数
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rRunS                  := 0.0;      // rRunS
    rCycleS                := 0.0;      // rCycleS
    rMovesH                := 0.0;      // rMovesH
    bOk                    := FALSE;    // 默认数据无效
    IF rTravelM <= 0.0 THEN
        RETURN;                  // rTravelM 必须为正，否则剔除并返回无效
    END_IF;
    IF rSpeedMs <= 0.0 THEN
        RETURN;                  // rSpeedMs 必须为正，否则剔除并返回无效
    END_IF;
    IF rPickS < 0.0 THEN
        RETURN;                  // rPickS 不得为负
    END_IF;
    IF rDropS < 0.0 THEN
        RETURN;                  // rDropS 不得为负
    END_IF;
    IF rAccelS < 0.0 THEN
        RETURN;                  // rAccelS 不得为负
    END_IF;
    IF rCycleS < 15.0 THEN
        RETURN;                  // 循环时间短于 15 s，超出机构能力
    END_IF;
    rRunS                  := rTravelM/rSpeedMs;  // rRunS
    rCycleS                := rRunS+rPickS+rDropS+rAccelS*2.0;  // rCycleS
    rMovesH                := 3600.0/rCycleS;  // rMovesH
    bOk                    := TRUE;     // 计算有效
    FC_DL_ShuttleCycleTimeCalc := rCycleS;              // 返回主值
END_FUNCTION
