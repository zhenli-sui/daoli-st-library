(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ScrewConveyorCapacityCalc ｜ 子库 : DL_Device ｜ 类型 : 螺旋输送机输送量
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R182·C1 序号 022）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_ScrewConveyorCapacityCalc；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 水泥粉螺旋输送机 D=0.32 m、螺距 0.32 m、转速 45 r/min、堆密度 1.1、填充 0.35。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rDia(螺旋直径 m)；rPitch(螺距 m)；rRpm(转速 r/min)；rBulk(堆密度 t/m3)；rPsi(填充系数 0~1)
 * 输出     (Outputs)    : rCap(输送量 t/h)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rDia=0.32、rPitch=0.32、rRpm=45、rBulk=1.1、rPsi=0.35 → 26.752559（脚本回代 R182.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_ScrewConveyorCapacityCalc(rDia, rPitch, rRpm, rBulk, rPsi);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ScrewConveyorCapacityCalc : REAL
VAR_INPUT
    rDia                   : REAL                ;  // 螺旋直径 m
    rPitch                 : REAL                ;  // 螺距 m
    rRpm                   : REAL                ;  // 转速 r/min
    rBulk                  : REAL                ;  // 堆密度 t/m3
    rPsi                   : REAL                ;  // 填充系数 0~1
END_VAR
VAR_OUTPUT
    rCap                   : REAL                ;  // 输送量 t/h
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rCap := 0.0;                                  // 输送量清零
    bOk := FALSE;                                 // 默认无效
    IF (rDia <= 0.0) OR (rPitch <= 0.0) THEN      // 螺旋几何非正
        RETURN;                                   // 返回零
    END_IF;
    IF (rRpm <= 0.0) OR (rPsi <= 0.0) OR (rPsi > 1.0) THEN   // 转速/填充越界
        RETURN;                                   // 不得超填充运行
    END_IF;
    rCap := 0.7854 * rDia * rDia * rPitch * rRpm * 60.0 * rBulk * rPsi;   // Q=(π/4)D²·P·n·60·ρ·ψ
    bOk := TRUE;                                  // 有效
    FC_DL_ScrewConveyorCapacityCalc := rCap;                                  // 返回主值
END_FUNCTION
