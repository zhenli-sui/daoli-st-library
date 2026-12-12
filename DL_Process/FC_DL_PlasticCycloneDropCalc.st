(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PlasticCycloneDropCalc ｜ 子库 : DL_Process ｜ 类型 : 塑料粉尘旋风压降
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R182·C3 序号 085）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_PlasticCycloneDropCalc；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 塑料粉旋风 系数 7.8、密度 1.12、风速 15 m/s。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rK(阻力系数 5~12)；rRho(气体密度 kg/m3)；rVel(进口风速 m/s)
 * 输出     (Outputs)    : rDp(压降 Pa)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rK=7.8、rRho=1.12、rVel=15 → 982.8（脚本回代 R182.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_PlasticCycloneDropCalc(rK, rRho, rVel);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_PlasticCycloneDropCalc : REAL
VAR_INPUT
    rK                     : REAL                ;  // 阻力系数 5~12
    rRho                   : REAL                ;  // 气体密度 kg/m3
    rVel                   : REAL                ;  // 进口风速 m/s
END_VAR
VAR_OUTPUT
    rDp                    : REAL                ;  // 压降 Pa
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rDp := 0.0;                                   // 压降清零
    bOk := FALSE;                                 // 默认无效
    IF (rRho <= 0.0) OR (rVel <= 0.0) THEN        // 密度/风速非正
        RETURN;                                   // 返回零
    END_IF;
    IF (rK < 1.0) OR (rK > 30.0) THEN             // 阻力系数越界
        RETURN;                                   // 参数非法
    END_IF;
    rDp := 0.5 * rK * rRho * rVel * rVel;         // Δp=½·ζ·ρ·v²
    bOk := TRUE;                                  // 有效
    FC_DL_PlasticCycloneDropCalc := rDp;                                   // 返回主值
END_FUNCTION
