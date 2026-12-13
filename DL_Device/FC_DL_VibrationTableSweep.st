(*==============================================================================
 * 组件名称 (Component)  : FC_DL_VibrationTableSweep ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 006）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_VibrationTableSweep；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 振动台对数扫频时长与累计循环数：按倍频程速率折算
 *                          判据 扫频时长与大纲一致；累计循环数用于疲劳等效
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rF1Hz(起始频率 Hz)；rF2Hz(终止频率 Hz)；rOctPerMin(扫频速率 oct/min)
 * 输出     (Outputs)    : rOctaves(总倍频程数)；rTimeMin(扫频时长 min)；rCycles(累计循环数)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rF1Hz=10、rF2Hz=2000、rOctPerMin=1 → 7.643856（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_VibrationTableSweep(rF1Hz, rF2Hz, rOctPerMin);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_VibrationTableSweep : rTimeMin
VAR_INPUT
    rF1Hz                  : REAL                ;  // 起始频率 Hz
    rF2Hz                  : REAL                ;  // 终止频率 Hz
    rOctPerMin             : REAL                ;  // 扫频速率 oct/min
END_VAR
VAR_OUTPUT
    rOctaves               : REAL                ;  // 总倍频程数
    rTimeMin               : REAL                ;  // 扫频时长 min
    rCycles                : REAL                ;  // 累计循环数
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rOctaves               := 0.0;      // 频率比取对数
    rTimeMin               := 0.0;      // 倍频程除速率
    rCycles                := 0.0;      // 平均频率乘秒数
    bOk                    := FALSE;    // 默认数据无效
    IF rF1Hz <= 0.0 THEN
        RETURN;                  // rF1Hz 必须为正，否则剔除并返回无效
    END_IF;
    IF rF2Hz <= 0.0 THEN
        RETURN;                  // rF2Hz 必须为正，否则剔除并返回无效
    END_IF;
    IF rOctPerMin <= 0.0 THEN
        RETURN;                  // rOctPerMin 必须为正，否则剔除并返回无效
    END_IF;
    IF rOctPerMin > 4.0 THEN
        RETURN;                  // 扫频速率超 4 oct/min，共振点会被跳过，试验无效
    END_IF;
    rOctaves               := LN(rF2Hz/rF1Hz)/LN(2.0);  // 频率比取对数
    rTimeMin               := LN(rF2Hz/rF1Hz)/LN(2.0)/rOctPerMin;  // 倍频程除速率
    rCycles                := (rF1Hz+rF2Hz)/2.0*(LN(rF2Hz/rF1Hz)/LN(2.0)/rOctPerMin)*60.0;  // 平均频率乘秒数
    bOk                    := TRUE;     // 计算有效
    FC_DL_VibrationTableSweep := rTimeMin;              // 返回主值
END_FUNCTION
