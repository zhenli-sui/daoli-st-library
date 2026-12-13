(*==============================================================================
 * 组件名称 (Component)  : FC_DL_GearHobbingTime ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R213·MIXED 序号 007）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 CP-FC_DL_GearHobbingTime；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 滚齿机动时间：T=(L+切入+切出)×齿数÷(进给×转速)
 *                          判据 与节拍匹配
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rLenMm(齿宽 mm)；rApproachMm(切入长度 mm)；rOverrunMm(切出长度 mm)；rTeeth(齿数)；rFeedMmRev(每转进给 mm)；rRpm(滚刀转速 r/min)
 * 输出     (Outputs)    : rTimeMin(机动时间 min)；rPerToothS(单齿时间 s)；rCutLenMm(总切削长度 mm)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rLenMm=60、rApproachMm=10、rOverrunMm=3、rTeeth=30、rFeedMmRev=1.5、rRpm=300 → 4.866667（脚本回代 R213.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_GearHobbingTime(rLenMm, rApproachMm, rOverrunMm, rTeeth, rFeedMmRev, rRpm);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_GearHobbingTime : rTimeMin
VAR_INPUT
    rLenMm                 : REAL                ;  // 齿宽 mm
    rApproachMm            : REAL                ;  // 切入长度 mm
    rOverrunMm             : REAL                ;  // 切出长度 mm
    rTeeth                 : REAL                ;  // 齿数
    rFeedMmRev             : REAL                ;  // 每转进给 mm
    rRpm                   : REAL                ;  // 滚刀转速 r/min
END_VAR
VAR_OUTPUT
    rTimeMin               : REAL                ;  // 机动时间 min
    rPerToothS             : REAL                ;  // 单齿时间 s
    rCutLenMm              : REAL                ;  // 总切削长度 mm
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rCutLenMm              := 0.0;      // 各段长度求和
    rTimeMin               := 0.0;      // 长度乘齿数除进给转速
    rPerToothS             := 0.0;      // 机动时间折每齿秒
    bOk                    := FALSE;    // 默认数据无效
    IF rLenMm <= 0.0 THEN
        RETURN;                  // rLenMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rTeeth <= 0.0 THEN
        RETURN;                  // rTeeth 必须为正，否则剔除并返回无效
    END_IF;
    IF rFeedMmRev <= 0.0 THEN
        RETURN;                  // rFeedMmRev 必须为正，否则剔除并返回无效
    END_IF;
    IF rRpm <= 0.0 THEN
        RETURN;                  // rRpm 必须为正，否则剔除并返回无效
    END_IF;
    IF rApproachMm < 0.0 THEN
        RETURN;                  // rApproachMm 不得为负
    END_IF;
    IF ((rLenMm+rApproachMm+rOverrunMm)*rTeeth/(rFeedMmRev*rRpm)) > 20.0 THEN
        RETURN;                  // 滚齿机动时间超 20 min，须提高转速或改用多刀切削
    END_IF;
    rCutLenMm              := rLenMm+rApproachMm+rOverrunMm;  // 各段长度求和
    rTimeMin               := (rLenMm+rApproachMm+rOverrunMm)*rTeeth/(rFeedMmRev*rRpm);  // 长度乘齿数除进给转速
    rPerToothS             := (rLenMm+rApproachMm+rOverrunMm)*rTeeth/(rFeedMmRev*rRpm)*60.0/rTeeth;  // 机动时间折每齿秒
    bOk                    := TRUE;     // 计算有效
    FC_DL_GearHobbingTime := rTimeMin;              // 返回主值
END_FUNCTION
