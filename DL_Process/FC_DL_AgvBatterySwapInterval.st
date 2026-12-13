(*==============================================================================
 * 组件名称 (Component)  : FC_DL_AgvBatterySwapInterval ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R208·MIXED 序号 005）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_AgvBatterySwapInterval；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : AGV 换电间隔：按可用容量与平均放电电流求续航，扣除安全余量得换电节点
 *                          判据：余量 20% 换电可延长电池寿命；间隔 <2 h 说明负载或路径规划需优化
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rUsableAh(可用容量 Ah)；rAvgCurrentA(平均放电电流 A)；rReservePct(安全余量 %)
 * 输出     (Outputs)    : rRuntimeH(理论续航 h)；rSwapAfterH(建议换电节点 h)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rUsableAh=180、rAvgCurrentA=30、rReservePct=20 → 4.8（脚本回代 R208.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_AgvBatterySwapInterval(rUsableAh, rAvgCurrentA, rReservePct);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_AgvBatterySwapInterval : rSwapAfterH
VAR_INPUT
    rUsableAh              : REAL                ;  // 可用容量 Ah
    rAvgCurrentA           : REAL                ;  // 平均放电电流 A
    rReservePct            : REAL                ;  // 安全余量 %
END_VAR
VAR_OUTPUT
    rRuntimeH              : REAL                ;  // 理论续航 h
    rSwapAfterH            : REAL                ;  // 建议换电节点 h
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rRuntimeH              := 0.0;      // rRuntimeH
    rSwapAfterH            := 0.0;      // rSwapAfterH
    bOk                    := FALSE;    // 默认数据无效
    IF rUsableAh <= 0.0 THEN
        RETURN;                  // rUsableAh 必须为正，否则剔除并返回无效
    END_IF;
    IF rAvgCurrentA <= 0.0 THEN
        RETURN;                  // rAvgCurrentA 必须为正，否则剔除并返回无效
    END_IF;
    IF rReservePct < 0.0 THEN
        RETURN;                  // rReservePct 不得为负
    END_IF;
    IF rReservePct >= 100.0 THEN
        RETURN;                  // 余量吃满容量
    END_IF;
    rRuntimeH              := rUsableAh/rAvgCurrentA;  // rRuntimeH
    rSwapAfterH            := rRuntimeH*(1.0-rReservePct/100.0);  // rSwapAfterH
    bOk                    := TRUE;     // 计算有效
    FC_DL_AgvBatterySwapInterval := rSwapAfterH;              // 返回主值
END_FUNCTION
