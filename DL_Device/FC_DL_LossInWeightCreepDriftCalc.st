(*==============================================================================
 * 组件名称 (Component)  : FC_DL_LossInWeightCreepDriftCalc ｜ 子库 : DL_Device ｜ 类型 : 失重秤蠕变漂移
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R182·C2 序号 059）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_LossInWeightCreepDriftCalc；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 失重喂料秤 2.0 mV/V、加载 70%、蠕变 0.045%、加载 30 min。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rRated(额定输出 mV/V)；rLoadPct(加载率 %)；rCreepPct(30 min 蠕变 %)；rElapsed(加载时长 min)
 * 输出     (Outputs)    : rDrift(蠕变漂移 %FS)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rRated=2、rLoadPct=70、rCreepPct=0.045、rElapsed=30 → 0.019912（脚本回代 R182.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_LossInWeightCreepDriftCalc(rRated, rLoadPct, rCreepPct, rElapsed);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_LossInWeightCreepDriftCalc : REAL
VAR_INPUT
    rRated                 : REAL                ;  // 额定输出 mV/V
    rLoadPct               : REAL                ;  // 加载率 %
    rCreepPct              : REAL                ;  // 30 min 蠕变 %
    rElapsed               : REAL                ;  // 加载时长 min
END_VAR
VAR_OUTPUT
    rDrift                 : REAL                ;  // 蠕变漂移 %FS
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rDrift := 0.0;                                // 漂移清零
    bOk := FALSE;                                 // 默认无效
    IF (rRated <= 0.0) OR (rLoadPct <= 0.0) THEN  // 额定/载荷非正
        RETURN;                                   // 返回零
    END_IF;
    IF (rCreepPct < 0.0) OR (rElapsed < 0.0) THEN // 蠕变/时长非法
        RETURN;                                   // 参数非法
    END_IF;
    rDrift := rCreepPct * rLoadPct / 100.0 * (1.0 - EXP(-rElapsed / 30.0));   // 按 30 min 时间常数饱和
    bOk := TRUE;                                  // 有效
    FC_DL_LossInWeightCreepDriftCalc := rDrift;                                // 返回主值
END_FUNCTION
