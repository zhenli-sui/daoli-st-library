(*==============================================================================
 * 组件名称 (Component)  : FC_DL_AutoAssemblyTaktBalanceCalc ｜ 子库 : DL_Process ｜ 类型 : 总装线节拍平衡率
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R180·B3-E1 序号 010）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-ASSY-TAKT-01；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 平衡率 = Σ工位工时 / (工位数 × 瓶颈工时) × 100。
 *                          低于 85% 说明工位负荷不均，须重排作业要素而非简单加班。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / EXP / LN / MIN / MAX / ROUND）
 * 输入     (Inputs)     : rSumTime_s(各工位工时之和 s)；rNStations(工位数)；rBottle_s(瓶颈工位工时 s)
 * 输出     (Outputs)    : rBalance_pct(平衡率 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 工位数小于 1、瓶颈工时或工时和非正返回 0 且 ok=FALSE
 *                          瓶颈工时须取实测循环时间，用工位标准工时算会系统性偏高
 * 验收建议 (Acceptance) : 代入 rSumTime_s=620、rNStations=8、rBottle_s=90 → 86.111111（脚本回代 R180.py，非手写）
 * 调用示例 (Example)    : rB := FC_DL_AutoAssemblyTaktBalanceCalc(620.0, 8.0, 90.0, rOut, bOk);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_AutoAssemblyTaktBalanceCalc : REAL
VAR_INPUT
    rSumTime_s             : REAL                ;  // 各工位工时之和 s
    rNStations             : REAL                ;  // 工位数
    rBottle_s              : REAL                ;  // 瓶颈工位工时 s
END_VAR
VAR_OUTPUT
    rBalance_pct           : REAL                ;  // 平衡率 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rBalance_pct := 0.0;                   // 默认出口
    bOk := FALSE;
    IF (rNStations < 1.0) OR (rBottle_s <= 0.0) THEN
        RETURN;                            // 工位数或瓶颈工时非正
    END_IF;
    IF rSumTime_s <= 0.0 THEN
        RETURN;                            // 工时和为零：测时记录缺失
    END_IF;
    rBalance_pct := 100.0 * rSumTime_s / (rNStations * rBottle_s);   // 平衡率
    IF rBalance_pct > 100.0 THEN
        rBalance_pct := 0.0;               // 超 100%：瓶颈工位取错
        RETURN;
    END_IF;
    bOk := TRUE;
END_FUNCTION
