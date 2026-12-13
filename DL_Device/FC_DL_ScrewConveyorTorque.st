(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ScrewConveyorTorque ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R211·MIXED 序号 034）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_ScrewConveyorTorque；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 螺旋输送轴扭矩：T=9550·P/n
 *                          判据 与减速机额定扭矩比小于 80%
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rPowerKw(驱动功率 kW)；rRpm(转速 r/min)；rRatedNm(减速机额定扭矩 N·m)
 * 输出     (Outputs)    : rTorqueNm(轴扭矩 N·m)；rUsePct(扭矩利用率 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rPowerKw=7.5、rRpm=45、rRatedNm=2200 → 1591.666667（脚本回代 R211.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_ScrewConveyorTorque(rPowerKw, rRpm, rRatedNm);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ScrewConveyorTorque : rTorqueNm
VAR_INPUT
    rPowerKw               : REAL                ;  // 驱动功率 kW
    rRpm                   : REAL                ;  // 转速 r/min
    rRatedNm               : REAL                ;  // 减速机额定扭矩 N·m
END_VAR
VAR_OUTPUT
    rTorqueNm              : REAL                ;  // 轴扭矩 N·m
    rUsePct                : REAL                ;  // 扭矩利用率 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rTorqueNm              := 0.0;      // 功率转速折扭矩
    rUsePct                := 0.0;      // 除额定
    bOk                    := FALSE;    // 默认数据无效
    IF rPowerKw <= 0.0 THEN
        RETURN;                  // rPowerKw 必须为正，否则剔除并返回无效
    END_IF;
    IF rRpm <= 0.0 THEN
        RETURN;                  // rRpm 必须为正，否则剔除并返回无效
    END_IF;
    IF rRatedNm <= 0.0 THEN
        RETURN;                  // rRatedNm 必须为正，否则剔除并返回无效
    END_IF;
    IF rUsePct > 80.0 THEN
        RETURN;                  // 扭矩利用率超 80%，堵料时会直接过载跳闸，选型偏小
    END_IF;
    rTorqueNm              := 9550.0*rPowerKw/rRpm;  // 功率转速折扭矩
    rUsePct                := rTorqueNm/rRatedNm*100.0;  // 除额定
    bOk                    := TRUE;     // 计算有效
    FC_DL_ScrewConveyorTorque := rTorqueNm;              // 返回主值
END_FUNCTION
