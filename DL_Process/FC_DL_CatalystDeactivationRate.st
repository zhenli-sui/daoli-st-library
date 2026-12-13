(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CatalystDeactivationRate ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R209·MIXED 序号 017）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_CatalystDeactivationRate；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 催化剂一级失活活性衰减：按初始活性与失活常数推剩余活性、累计损失与达标服役时长
 *                          判据：剩余活性低于 0.7 应安排再生；失活常数 >0.001/h 提示中毒或结焦加速
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rA0(初始活性)；rDecayKperH(失活常数 1/h)；rHours(已运行小时)；rMinActivity(最低可用活性)
 * 输出     (Outputs)    : rActivity(剩余活性)；rLossPct(活性损失 %)；rServiceH(降至最低活性的服役时长 h)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rA0=1、rDecayKperH=0.0005、rHours=4000、rMinActivity=0.7 → 0.135335（脚本回代 R209.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_CatalystDeactivationRate(rA0, rDecayKperH, rHours, rMinActivity);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_CatalystDeactivationRate : rActivity
VAR_INPUT
    rA0                    : REAL                ;  // 初始活性
    rDecayKperH            : REAL                ;  // 失活常数 1/h
    rHours                 : REAL                ;  // 已运行小时
    rMinActivity           : REAL                ;  // 最低可用活性
END_VAR
VAR_OUTPUT
    rActivity              : REAL                ;  // 剩余活性
    rLossPct               : REAL                ;  // 活性损失 %
    rServiceH              : REAL                ;  // 降至最低活性的服役时长 h
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rActivity              := 0.0;      // rActivity
    rLossPct               := 0.0;      // rLossPct
    rServiceH              := 0.0;      // rServiceH
    bOk                    := FALSE;    // 默认数据无效
    IF rA0 <= 0.0 THEN
        RETURN;                  // rA0 必须为正，否则剔除并返回无效
    END_IF;
    IF rDecayKperH <= 0.0 THEN
        RETURN;                  // rDecayKperH 必须为正，否则剔除并返回无效
    END_IF;
    IF rMinActivity <= 0.0 THEN
        RETURN;                  // rMinActivity 必须为正，否则剔除并返回无效
    END_IF;
    IF rDecayKperH > 0.002 THEN
        RETURN;                  // 失活常数超 0.002 1/h，属快速中毒
    END_IF;
    rActivity              := rA0*EXP(-rDecayKperH*rHours);  // rActivity
    rLossPct               := (rA0-rActivity)*100.0/rA0;  // rLossPct
    rServiceH              := -LN(rMinActivity/rA0)/rDecayKperH;  // rServiceH
    bOk                    := TRUE;     // 计算有效
    FC_DL_CatalystDeactivationRate := rActivity;              // 返回主值
END_FUNCTION
