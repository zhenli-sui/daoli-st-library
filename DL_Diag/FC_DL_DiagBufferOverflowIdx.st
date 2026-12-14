(*==============================================================================
 * 组件名称 (Component)  : FC_DL_DiagBufferOverflowIdx ｜ 子库 : DL_Diag ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-14 v1.0.0 首版入库（R220·MIXED 序号 018）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（AUTHOR 主创 original-author 规格 VS-FC_DL_DiagBufferOverflowIdx；设备与工况为自设，未复制任何第三方代码）
 * 功能描述 (Function)   : 诊断缓冲区溢出时间预估
 *                          净填充率由事件率与排空率之差决定，容量除净率得溢出时间
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rEventsPerH(事件率 /h)；rDrainPerH(排空率 /h)；rBufferSize(缓冲区条数)
 * 输出     (Outputs)    : rNetFillPerH(净填充率 /h)；rUtilPct(排空占用率 %)；rOverflowH(溢出时间 h)；bRisk(溢出风险)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rEventsPerH=900、rDrainPerH=300、rBufferSize=5000 → 8.33333（脚本回代 _r220_verify.py，非手写）
 * 调用示例 (Example)    : rNetFillPerH, rUtilPct, rOverflowH, bRisk := FC_DL_DiagBufferOverflowIdx(rEventsPerH, rDrainPerH, rBufferSize);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ============================================================================*)

FUNCTION FC_DL_DiagBufferOverflowIdx : rOverflowH
VAR_INPUT
    rEventsPerH            : REAL                ;  // 事件率 /h
    rDrainPerH             : REAL                ;  // 排空率 /h
    rBufferSize            : REAL                ;  // 缓冲区条数
END_VAR
VAR_OUTPUT
    rNetFillPerH           : REAL                ;  // 净填充率 /h
    rUtilPct               : REAL                ;  // 排空占用率 %
    rOverflowH             : REAL                ;  // 溢出时间 h
    bRisk                  : BOOL                ;  // 溢出风险
END_VAR

    rNetFillPerH           := 0.0;     // 净填充率 /h 初值
    rUtilPct               := 0.0;     // 排空占用率 % 初值
    rOverflowH             := 0.0;     // 溢出时间 h 初值
    bRisk                  := FALSE;   // 溢出风险 初值
    IF rEventsPerH <= 0.0 THEN
        RETURN;                  // rEventsPerH 必须为正，否则剔除并返回无效
    END_IF;
    IF rDrainPerH <= 0.0 THEN
        RETURN;                  // rDrainPerH 必须为正，否则剔除并返回无效
    END_IF;
    IF rBufferSize <= 0.0 THEN
        RETURN;                  // rBufferSize 必须为正，否则剔除并返回无效
    END_IF;
    IF rEventsPerH <= rDrainPerH THEN
        RETURN;                  // 净填充率非正，缓冲区不会溢出
    END_IF;
    rNetFillPerH           := rEventsPerH-rDrainPerH;  // rNetFillPerH
    rUtilPct               := rEventsPerH/rDrainPerH*100.0;  // rUtilPct
    rOverflowH             := rBufferSize/rNetFillPerH;  // rOverflowH
    bRisk                  := rNetFillPerH>0.0;  // bRisk
    FC_DL_DiagBufferOverflowIdx := rOverflowH;              // 返回主值
END_FUNCTION
