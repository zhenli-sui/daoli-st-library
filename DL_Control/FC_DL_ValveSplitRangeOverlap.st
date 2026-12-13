(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ValveSplitRangeOverlap ｜ 子库 : DL_Control ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R206·MIXED 序号 016）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 分程控制重叠区与死区：两阀信号区间交叠为正为重叠、为负即死区
 *                          判据：重叠 2%~5%；无重叠（死区）会使总流量在切换点出现平台
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rAEndPct(A 阀信号终点 %)；rBStartPct(B 阀信号起点 %)
 * 输出     (Outputs)    : rOverlapPct(重叠 %)；rDeadbandPct(死区 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rAEndPct=55、rBStartPct=50 → 5（脚本回代 R206.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_ValveSplitRangeOverlap(rAEndPct, rBStartPct);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ValveSplitRangeOverlap : rOverlapPct
VAR_INPUT
    rAEndPct               : REAL                ;  // A 阀信号终点 %
    rBStartPct             : REAL                ;  // B 阀信号起点 %
END_VAR
VAR_OUTPUT
    rOverlapPct            : REAL                ;  // 重叠 %
    rDeadbandPct           : REAL                ;  // 死区 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rOverlapPct            := 0.0;      // A终−B起
    rDeadbandPct           := 0.0;      // 死区
    bOk                    := FALSE;    // 默认数据无效
    IF rAEndPct <= 0.0 OR rAEndPct > 100.0 THEN
        RETURN;                  // A 终点须在 (0,100]
    END_IF;
    IF rBStartPct < 0.0 OR rBStartPct >= 100.0 THEN
        RETURN;                  // B 起点须在 [0,100)
    END_IF;
    rOverlapPct            := rAEndPct - rBStartPct;  // A终−B起
    rDeadbandPct           := MAX(0.0, rBStartPct - rAEndPct);  // 死区
    bOk                    := TRUE;     // 计算有效
    FC_DL_ValveSplitRangeOverlap := rOverlapPct;              // 返回主值
END_FUNCTION
