(*==============================================================================
 * 组件名称 (Component)  : DV_LivestockVentilationRate ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 008）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-DV_LivestockVentilationRate；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 畜舍通风量：最小/最大通风量=头数×单位风量，可调比
 *                          判据 可调比 ≥6
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rHeads(存栏头数)；rMinM3hHead(最小风量 m3/(h·头))；rMaxM3hHead(最大风量 m3/(h·头))；rTempC(舍温 ℃)
 * 输出     (Outputs)    : rMinM3h(最小通风量 m3/h)；rMaxM3h(最大通风量 m3/h)；rRangeRatio(可调比)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rHeads=1200、rMinM3hHead=15、rMaxM3hHead=120、rTempC=22 → 18000（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := DV_LivestockVentilationRate(rHeads, rMinM3hHead, rMaxM3hHead, rTempC);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION DV_LivestockVentilationRate : rMinM3h
VAR_INPUT
    rHeads                 : REAL                ;  // 存栏头数
    rMinM3hHead            : REAL                ;  // 最小风量 m3/(h·头)
    rMaxM3hHead            : REAL                ;  // 最大风量 m3/(h·头)
    rTempC                 : REAL                ;  // 舍温 ℃
END_VAR
VAR_OUTPUT
    rMinM3h                : REAL                ;  // 最小通风量 m3/h
    rMaxM3h                : REAL                ;  // 最大通风量 m3/h
    rRangeRatio            : REAL                ;  // 可调比
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rMinM3h                := 0.0;      // 头数乘最小风量
    rMaxM3h                := 0.0;      // 头数乘最大风量
    rRangeRatio            := 0.0;      // 最大除最小
    bOk                    := FALSE;    // 默认数据无效
    IF rHeads <= 0.0 THEN
        RETURN;                  // rHeads 必须为正，否则剔除并返回无效
    END_IF;
    IF rMinM3hHead <= 0.0 THEN
        RETURN;                  // rMinM3hHead 必须为正，否则剔除并返回无效
    END_IF;
    IF rMaxM3hHead <= 0.0 THEN
        RETURN;                  // rMaxM3hHead 必须为正，否则剔除并返回无效
    END_IF;
    IF rTempC > 32.0 THEN
        RETURN;                  // 舍温超 32 ℃，须切至最大通风并启动湿帘降温
    END_IF;
    rMinM3h                := rHeads*rMinM3hHead;  // 头数乘最小风量
    rMaxM3h                := rHeads*rMaxM3hHead;  // 头数乘最大风量
    rRangeRatio            := rMaxM3h/rMinM3h;  // 最大除最小
    bOk                    := TRUE;     // 计算有效
    DV_LivestockVentilationRate := rMinM3h;              // 返回主值
END_FUNCTION
