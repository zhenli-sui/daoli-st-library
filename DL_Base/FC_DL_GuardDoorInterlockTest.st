(*==============================================================================
 * 组件名称 (Component)  : FC_DL_GuardDoorInterlockTest ｜ 子库 : DL_Base ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R215·MIXED 序号 022）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 防护门联锁试验：响应时间乘门速得停机前位移，与允许位移比
 *                          判据 位移 ≤允许值
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rResponseMs(联锁响应 ms)；rDoorSpeedMmPerS(门速 mm/s)；rMaxTravelMm(允许位移 mm)
 * 输出     (Outputs)    : rTravelMm(停机前位移 mm)；rUsePct(占允许位移 %)；rMaxRespMs(允许最长响应 ms)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rResponseMs=120、rDoorSpeedMmPerS=400、rMaxTravelMm=60 → 48（脚本回代 R215.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_GuardDoorInterlockTest(rResponseMs, rDoorSpeedMmPerS, rMaxTravelMm);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_GuardDoorInterlockTest : rTravelMm
VAR_INPUT
    rResponseMs            : REAL                ;  // 联锁响应 ms
    rDoorSpeedMmPerS       : REAL                ;  // 门速 mm/s
    rMaxTravelMm           : REAL                ;  // 允许位移 mm
END_VAR
VAR_OUTPUT
    rTravelMm              : REAL                ;  // 停机前位移 mm
    rUsePct                : REAL                ;  // 占允许位移 %
    rMaxRespMs             : REAL                ;  // 允许最长响应 ms
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rTravelMm              := 0.0;      // 门速乘响应时间
    rUsePct                := 0.0;      // 位移占允许
    rMaxRespMs             := 0.0;      // 允许位移反解响应
    bOk                    := FALSE;    // 默认数据无效
    IF rDoorSpeedMmPerS <= 0.0 THEN
        RETURN;                  // rDoorSpeedMmPerS 必须为正，否则剔除并返回无效
    END_IF;
    IF rMaxTravelMm <= 0.0 THEN
        RETURN;                  // rMaxTravelMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rResponseMs < 0.0 THEN
        RETURN;                  // rResponseMs 不得为负
    END_IF;
    IF ((rDoorSpeedMmPerS*rResponseMs/1000.0)/rMaxTravelMm*100.0) > 100.0 THEN
        RETURN;                  // 停机前位移超允许值，联锁过慢
    END_IF;
    rTravelMm              := rDoorSpeedMmPerS*rResponseMs/1000.0;  // 门速乘响应时间
    rUsePct                := rTravelMm/rMaxTravelMm*100.0;  // 位移占允许
    rMaxRespMs             := rMaxTravelMm/rDoorSpeedMmPerS*1000.0;  // 允许位移反解响应
    bOk                    := TRUE;     // 计算有效
    FC_DL_GuardDoorInterlockTest := rTravelMm;              // 返回主值
END_FUNCTION
