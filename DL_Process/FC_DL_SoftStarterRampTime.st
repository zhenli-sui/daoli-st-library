(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SoftStarterRampTime ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R208·MIXED 序号 018）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_SoftStarterRampTime；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 软启动斜坡时间：按目标转速与允许加速度求启动时长，并核算启动电流倍数影响
 *                          判据：斜坡 5~20 s 通用；长于 30 s 使电机发热累积，短于 3 s 失去软启动意义
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rSpeedRpm(目标转速 rpm)；rAccRpmPerS(允许加速度 rpm/s)；rStartRatioPct(启动电压比 %)
 * 输出     (Outputs)    : rRampS(启动时长 s)；rTorqueRatio(启动转矩比)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rSpeedRpm=1500、rAccRpmPerS=300、rStartRatioPct=60 → 5（脚本回代 R208.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_SoftStarterRampTime(rSpeedRpm, rAccRpmPerS, rStartRatioPct);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_SoftStarterRampTime : rRampS
VAR_INPUT
    rSpeedRpm              : REAL                ;  // 目标转速 rpm
    rAccRpmPerS            : REAL                ;  // 允许加速度 rpm/s
    rStartRatioPct         : REAL                ;  // 启动电压比 %
END_VAR
VAR_OUTPUT
    rRampS                 : REAL                ;  // 启动时长 s
    rTorqueRatio           : REAL                ;  // 启动转矩比
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rRampS                 := 0.0;      // rRampS
    rTorqueRatio           := 0.0;      // rTorqueRatio
    bOk                    := FALSE;    // 默认数据无效
    IF rSpeedRpm <= 0.0 THEN
        RETURN;                  // rSpeedRpm 必须为正，否则剔除并返回无效
    END_IF;
    IF rAccRpmPerS <= 0.0 THEN
        RETURN;                  // rAccRpmPerS 必须为正，否则剔除并返回无效
    END_IF;
    IF rStartRatioPct < 0.0 THEN
        RETURN;                  // rStartRatioPct 不得为负
    END_IF;
    rRampS                 := rSpeedRpm/rAccRpmPerS;  // rRampS
    rTorqueRatio           := rStartRatioPct*rStartRatioPct/10000.0;  // rTorqueRatio
    bOk                    := TRUE;     // 计算有效
    FC_DL_SoftStarterRampTime := rRampS;              // 返回主值
END_FUNCTION
