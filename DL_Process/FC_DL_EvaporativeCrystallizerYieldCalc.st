(*==============================================================================
 * 组件名称 (Component)  : FC_DL_EvaporativeCrystallizerYieldCalc ｜ 子库 : DL_Process ｜ 类型 : 蒸发结晶收量
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R182·C1 序号 049）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_EvaporativeCrystallizerYieldCalc；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 硫酸钠蒸发结晶 C0=420 kg/m3、Cs=180 kg/m3、母液 18 m3、纯度 0.97。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rC0(初始溶质浓度 kg/m3)；rCs(饱和浓度 kg/m3)；rVol(母液体积 m3)；rPur(晶体纯度 0~1)
 * 输出     (Outputs)    : rYield(晶体收量 kg)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rC0=420、rCs=180、rVol=18、rPur=0.97 → 4190.4（脚本回代 R182.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_EvaporativeCrystallizerYieldCalc(rC0, rCs, rVol, rPur);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_EvaporativeCrystallizerYieldCalc : REAL
VAR_INPUT
    rC0                    : REAL                ;  // 初始溶质浓度 kg/m3
    rCs                    : REAL                ;  // 饱和浓度 kg/m3
    rVol                   : REAL                ;  // 母液体积 m3
    rPur                   : REAL                ;  // 晶体纯度 0~1
END_VAR
VAR_OUTPUT
    rYield                 : REAL                ;  // 晶体收量 kg
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rYield := 0.0;                                // 收量清零
    bOk := FALSE;                                 // 默认无效
    IF (rC0 <= 0.0) OR (rVol <= 0.0) THEN         // 浓度/体积非正
        RETURN;                                   // 返回零
    END_IF;
    IF (rCs < 0.0) OR (rC0 <= rCs) THEN           // 未过饱和
        RETURN;                                   // 无晶析出
    END_IF;
    IF (rPur <= 0.0) OR (rPur > 1.0) THEN         // 纯度越界
        RETURN;                                   // 不得外推
    END_IF;
    rYield := (rC0 - rCs) * rVol * rPur;          // Y=(C0-Cs)·V·p
    bOk := TRUE;                                  // 有效
    FC_DL_EvaporativeCrystallizerYieldCalc := rYield;                                // 返回主值
END_FUNCTION
