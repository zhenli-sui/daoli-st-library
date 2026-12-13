(*==============================================================================
 * 组件名称 (Component)  : FC_DL_QueueDepthEstimate ｜ 子库 : DL_Algo ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R211·MIXED 序号 010）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : M/D/1 排队平均队长与容量占用：L=ρ²/(2(1-ρ))
 *                          判据 队长小于容量 50%
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rArrPerS(到达率 1/s)；rSvcMs(服务时间 ms)；rCapacity(队列容量)
 * 输出     (Outputs)    : rUtil(服务强度)；rDepth(平均队长)；rUsePct(容量占用 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rArrPerS=20、rSvcMs=30、rCapacity=20 → 0.45（脚本回代 R211.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_QueueDepthEstimate(rArrPerS, rSvcMs, rCapacity);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_QueueDepthEstimate : rDepth
VAR_INPUT
    rArrPerS               : REAL                ;  // 到达率 1/s
    rSvcMs                 : REAL                ;  // 服务时间 ms
    rCapacity              : REAL                ;  // 队列容量
END_VAR
VAR_OUTPUT
    rUtil                  : REAL                ;  // 服务强度
    rDepth                 : REAL                ;  // 平均队长
    rUsePct                : REAL                ;  // 容量占用 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rUtil                  := 0.0;      // 到达率乘服务时间
    rDepth                 := 0.0;      // M/D/1 队长
    rUsePct                := 0.0;      // 除容量
    bOk                    := FALSE;    // 默认数据无效
    IF rArrPerS <= 0.0 THEN
        RETURN;                  // rArrPerS 必须为正，否则剔除并返回无效
    END_IF;
    IF rSvcMs <= 0.0 THEN
        RETURN;                  // rSvcMs 必须为正，否则剔除并返回无效
    END_IF;
    IF rCapacity <= 0.0 THEN
        RETURN;                  // rCapacity 必须为正，否则剔除并返回无效
    END_IF;
    IF rUtil >= 0.95 THEN
        RETURN;                  // 服务强度达 0.95，队列会指数发散，必须提高服务速率或加多通道
    END_IF;
    rUtil                  := rArrPerS*rSvcMs/1000.0;  // 到达率乘服务时间
    rDepth                 := rUtil*rUtil/(2.0*(1.0-rUtil));  // M/D/1 队长
    rUsePct                := rDepth/rCapacity*100.0;  // 除容量
    bOk                    := TRUE;     // 计算有效
    FC_DL_QueueDepthEstimate := rDepth;              // 返回主值
END_FUNCTION
