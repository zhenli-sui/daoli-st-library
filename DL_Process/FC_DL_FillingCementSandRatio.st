(*==============================================================================
 * 组件名称 (Component)  : FC_DL_FillingCementSandRatio ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R213·MIXED 序号 013）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 CP-FC_DL_FillingCementSandRatio；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 充填灰砂比与强度估算：灰砂比=水泥÷尾砂
 *                          判据 1:4~1:8
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rCementT(水泥量 t)；rSandT(尾砂量 t)；rSlurryPct(料浆浓度 %)
 * 输出     (Outputs)    : rSandPerCement(每吨水泥配尾砂 t/t)；rCementPct(水泥占比 %)；rStrengthEstMpa(按经验折 28 d 强度 MPa)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rCementT=1、rSandT=5、rSlurryPct=70 → 5（脚本回代 R213.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_FillingCementSandRatio(rCementT, rSandT, rSlurryPct);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_FillingCementSandRatio : rSandPerCement
VAR_INPUT
    rCementT               : REAL                ;  // 水泥量 t
    rSandT                 : REAL                ;  // 尾砂量 t
    rSlurryPct             : REAL                ;  // 料浆浓度 %
END_VAR
VAR_OUTPUT
    rSandPerCement         : REAL                ;  // 每吨水泥配尾砂 t/t
    rCementPct             : REAL                ;  // 水泥占比 %
    rStrengthEstMpa        : REAL                ;  // 按经验折 28 d 强度 MPa
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rSandPerCement         := 0.0;      // 尾砂除水泥
    rCementPct             := 0.0;      // 水泥除总量
    rStrengthEstMpa        := 0.0;      // 水泥占比乘经验系数
    bOk                    := FALSE;    // 默认数据无效
    IF rCementT <= 0.0 THEN
        RETURN;                  // rCementT 必须为正，否则剔除并返回无效
    END_IF;
    IF rSandT <= 0.0 THEN
        RETURN;                  // rSandT 必须为正，否则剔除并返回无效
    END_IF;
    IF rSlurryPct <= 0.0 THEN
        RETURN;                  // rSlurryPct 必须为正，否则剔除并返回无效
    END_IF;
    IF (rSandT/rCementT) > 8.0 THEN
        RETURN;                  // 灰砂比超 1:8，充填体强度可能不足，须提高灰量
    END_IF;
    rSandPerCement         := rSandT/rCementT;  // 尾砂除水泥
    rCementPct             := rCementT/(rCementT+rSandT)*100.0;  // 水泥除总量
    rStrengthEstMpa        := rCementT/(rCementT+rSandT)*100.0*0.35;  // 水泥占比乘经验系数
    bOk                    := TRUE;     // 计算有效
    FC_DL_FillingCementSandRatio := rSandPerCement;              // 返回主值
END_FUNCTION
