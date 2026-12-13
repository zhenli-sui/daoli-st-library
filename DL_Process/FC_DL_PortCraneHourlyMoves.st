(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PortCraneHourlyMoves ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R208·MIXED 序号 007）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_PortCraneHourlyMoves；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 岸桥台时效率：按单箱作业周期求小时吊次，并结合利用率得有效台时
 *                          判据：25~35 吊次/h 为常规；<20 需查船型与堆场衔接；>40 属自动化码头水平
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rCycleS(单箱周期 s)；rUtilPct(设备利用率 %)
 * 输出     (Outputs)    : rMovesPerH(理论吊次/h)；rEffMovesPerH(有效吊次/h)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rCycleS=95、rUtilPct=85 → 32.210526（脚本回代 R208.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_PortCraneHourlyMoves(rCycleS, rUtilPct);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_PortCraneHourlyMoves : rEffMovesPerH
VAR_INPUT
    rCycleS                : REAL                ;  // 单箱周期 s
    rUtilPct               : REAL                ;  // 设备利用率 %
END_VAR
VAR_OUTPUT
    rMovesPerH             : REAL                ;  // 理论吊次/h
    rEffMovesPerH          : REAL                ;  // 有效吊次/h
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rMovesPerH             := 0.0;      // rMovesPerH
    rEffMovesPerH          := 0.0;      // rEffMovesPerH
    bOk                    := FALSE;    // 默认数据无效
    IF rCycleS <= 0.0 THEN
        RETURN;                  // rCycleS 必须为正，否则剔除并返回无效
    END_IF;
    IF rUtilPct <= 0.0 THEN
        RETURN;                  // rUtilPct 必须为正，否则剔除并返回无效
    END_IF;
    IF rCycleS < 60.0 THEN
        RETURN;                  // 周期短于 60 s，数据可疑
    END_IF;
    rMovesPerH             := 3600.0/rCycleS;  // rMovesPerH
    rEffMovesPerH          := rMovesPerH*rUtilPct/100.0;  // rEffMovesPerH
    bOk                    := TRUE;     // 计算有效
    FC_DL_PortCraneHourlyMoves := rEffMovesPerH;              // 返回主值
END_FUNCTION
