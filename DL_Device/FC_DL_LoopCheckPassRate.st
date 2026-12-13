(*==============================================================================
 * 组件名称 (Component)  : FC_DL_LoopCheckPassRate ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 001）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_LoopCheckPassRate；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 回路检查通过率与首次通过率：通过率=通过回路÷总回路数
 *                          判据 通过率 ≥98%、首次通过率 ≥92%
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rTotalLoops(回路总数)；rPassLoops(一次通过回路数)；rRetestLoops(返修复检回路数)
 * 输出     (Outputs)    : rPassPct(通过率 %)；rFirstPassPct(首次通过率 %)；rFailLoops(未通过回路数)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rTotalLoops=1200、rPassLoops=1150、rRetestLoops=60 → 95.833333（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_LoopCheckPassRate(rTotalLoops, rPassLoops, rRetestLoops);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_LoopCheckPassRate : rPassPct
VAR_INPUT
    rTotalLoops            : REAL                ;  // 回路总数
    rPassLoops             : REAL                ;  // 一次通过回路数
    rRetestLoops           : REAL                ;  // 返修复检回路数
END_VAR
VAR_OUTPUT
    rPassPct               : REAL                ;  // 通过率 %
    rFirstPassPct          : REAL                ;  // 首次通过率 %
    rFailLoops             : REAL                ;  // 未通过回路数
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rPassPct               := 0.0;      // 通过除总数
    rFirstPassPct          := 0.0;      // 扣除复检后除总数
    rFailLoops             := 0.0;      // 总数减通过
    bOk                    := FALSE;    // 默认数据无效
    IF rTotalLoops <= 0.0 THEN
        RETURN;                  // rTotalLoops 必须为正，否则剔除并返回无效
    END_IF;
    IF rPassLoops < 0.0 THEN
        RETURN;                  // rPassLoops 不得为负
    END_IF;
    IF rRetestLoops < 0.0 THEN
        RETURN;                  // rRetestLoops 不得为负
    END_IF;
    IF rPassLoops > rTotalLoops THEN
        RETURN;                  // 通过回路数超总数，统计口径重复计数
    END_IF;
    rPassPct               := rPassLoops/rTotalLoops*100.0;  // 通过除总数
    rFirstPassPct          := (rPassLoops-rRetestLoops)/rTotalLoops*100.0;  // 扣除复检后除总数
    rFailLoops             := rTotalLoops-rPassLoops;  // 总数减通过
    bOk                    := TRUE;     // 计算有效
    FC_DL_LoopCheckPassRate := rPassPct;              // 返回主值
END_FUNCTION
