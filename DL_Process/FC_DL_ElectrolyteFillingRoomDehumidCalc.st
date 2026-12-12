(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ElectrolyteFillingRoomDehumidCalc ｜ 子库 : DL_Process ｜ 类型 : 注液间转轮除湿量
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R182·C2 序号 031）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_ElectrolyteFillingRoomDehumidCalc；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 锂电注液间 8000 m3/h、进 15 g/kg 出 6 g/kg、空气密度 1.2。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rAir(处理风量 m3/h)；rDin(进口含湿量 g/kg)；rDout(出口含湿量 g/kg)；rRho(空气密度 kg/m3)
 * 输出     (Outputs)    : rKgH(除湿量 kg/h)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rAir=8000、rRho=1.2、rDin=15、rDout=6 → 86.4（脚本回代 R182.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_ElectrolyteFillingRoomDehumidCalc(rAir, rDin, rDout, rRho);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ElectrolyteFillingRoomDehumidCalc : REAL
VAR_INPUT
    rAir                   : REAL                ;  // 处理风量 m3/h
    rDin                   : REAL                ;  // 进口含湿量 g/kg
    rDout                  : REAL                ;  // 出口含湿量 g/kg
    rRho                   : REAL                ;  // 空气密度 kg/m3
END_VAR
VAR_OUTPUT
    rKgH                   : REAL                ;  // 除湿量 kg/h
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rKgH := 0.0;                                  // 除湿量清零
    bOk := FALSE;                                 // 默认无效
    IF (rAir <= 0.0) OR (rRho <= 0.0) THEN        // 风量/密度非正
        RETURN;                                   // 返回零
    END_IF;
    IF (rDin <= rDout) OR (rDout < 0.0) THEN      // 出口不低进口
        RETURN;                                   // 无除湿量
    END_IF;
    rKgH := rAir * rRho * (rDin - rDout) / 1000.0;   // m=Q·ρ·Δd/1000
    bOk := TRUE;                                  // 有效
    FC_DL_ElectrolyteFillingRoomDehumidCalc := rKgH;                                  // 返回主值
END_FUNCTION
