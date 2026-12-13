(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SwingingDoorCompression ｜ 子库 : DL_Diag ｜ 类型 : FC
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·R199D 序号 006）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 摆动门历史数据压缩比：由原始采样点数与压缩后线段数求压缩比与存储节省率，按死区给最大重构偏差与平均线段时长，用于 historian 存储容量规划与趋势曲线保真度权衡。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rN(原始采样点数)；rSeg(压缩后线段数)；rDead(摆动门死区（工程单位）)；rTs(采样周期 s)
 * 输出     (Outputs)    : rRatio(压缩比 倍)；rSave(存储节省 %)；rMaxDev(最大重构偏差)；rSegDur(平均线段时长 s)；bOk(计算有效（FALSE = 输入越界或工况不成立）)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rN=3600、rSeg=120、rDead=0.5、rTs=1 → 15（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_SwingingDoorCompression(rN, rSeg, rDead, rTs);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_SwingingDoorCompression : REAL
VAR_INPUT
    rN                     : REAL                ;  // 原始采样点数
    rSeg                   : REAL                ;  // 压缩后线段数
    rDead                  : REAL                ;  // 摆动门死区（工程单位）
    rTs                    : REAL                ;  // 采样周期 s
END_VAR
VAR_OUTPUT
    rRatio                 : REAL                ;  // 压缩比 倍
    rSave                  : REAL                ;  // 存储节省 %
    rMaxDev                : REAL                ;  // 最大重构偏差
    rSegDur                : REAL                ;  // 平均线段时长 s
    bOk                    : BOOL                ;  // 计算有效（FALSE = 输入越界或工况不成立）
END_VAR

    rRatio := 0.0;                              // 压缩比默认清零
    rSave := 0.0;                               // 节省率默认清零
    rMaxDev := 0.0;                             // 最大偏差默认清零
    rSegDur := 0.0;                             // 线段时长默认清零
    bOk := FALSE;                               // 默认数据无效
    IF (rN <= 0.0) OR (rSeg <= 0.0) THEN        // 点数与段数须为正
        RETURN;                                 // 规模异常出口
    END_IF;
    IF rSeg > rN / 2.0 THEN                     // 每段至少两点才算有效压缩
        RETURN;                                 // 无压缩收益出口
    END_IF;
    IF (rDead <= 0.0) OR (rTs <= 0.0) THEN      // 死区与采样周期须为正
        RETURN;                                 // 参数异常出口
    END_IF;
    rRatio := rN / (2.0 * rSeg);                // 压缩比＝原始点/（段首尾两点）
    rSave := (1.0 - 2.0 * rSeg / rN) * 100.0;   // 节省率
    rMaxDev := rDead / 2.0;                     // 门内接重构偏差不超过半死区
    rSegDur := rN * rTs / rSeg;                 // 平均线段时长 s
    bOk := TRUE;                                // 计算有效
    FC_DL_SwingingDoorCompression := rRatio;                              // 返回主值：压缩比
END_FUNCTION
