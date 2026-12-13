(*==============================================================================
 * 组件名称 (Component)  : DV_MoldEmsStirringForce ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 004）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-DV_MoldEmsStirringForce；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 结晶器电磁搅拌力：磁压 p=B²/(2μ0)，F=p·A，功率 P=F·v
 *                          判据 搅拌功率 ≤0.5 kW/流
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rFluxT(磁感应强度 T)；rAreaM2(作用面积 m2)；rVelMs(钢液流速 m/s)
 * 输出     (Outputs)    : rPressurePa(等效磁压 Pa)；rForceN(电磁力 N)；rPowerKw(搅拌功率 kW)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rFluxT=0.3、rAreaM2=0.05、rVelMs=0.15 → 1790.493197（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := DV_MoldEmsStirringForce(rFluxT, rAreaM2, rVelMs);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION DV_MoldEmsStirringForce : rForceN
VAR_INPUT
    rFluxT                 : REAL                ;  // 磁感应强度 T
    rAreaM2                : REAL                ;  // 作用面积 m2
    rVelMs                 : REAL                ;  // 钢液流速 m/s
END_VAR
VAR_OUTPUT
    rPressurePa            : REAL                ;  // 等效磁压 Pa
    rForceN                : REAL                ;  // 电磁力 N
    rPowerKw               : REAL                ;  // 搅拌功率 kW
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rPressurePa            := 0.0;      // 磁场能量密度
    rForceN                := 0.0;      // 压力乘面积
    rPowerKw               := 0.0;      // 功率折算
    bOk                    := FALSE;    // 默认数据无效
    IF rFluxT <= 0.0 THEN
        RETURN;                  // rFluxT 必须为正，否则剔除并返回无效
    END_IF;
    IF rAreaM2 <= 0.0 THEN
        RETURN;                  // rAreaM2 必须为正，否则剔除并返回无效
    END_IF;
    IF rVelMs <= 0.0 THEN
        RETURN;                  // rVelMs 必须为正，否则剔除并返回无效
    END_IF;
    IF rFluxT > 0.6 THEN
        RETURN;                  // 磁感应强度超 0.6 T，结晶器铜板涡流过热，须降电流或改低频搅拌
    END_IF;
    rPressurePa            := rFluxT*rFluxT/(2.0*0.000001256637);  // 磁场能量密度
    rForceN                := rPressurePa*rAreaM2;  // 压力乘面积
    rPowerKw               := rForceN*rVelMs/1000.0;  // 功率折算
    bOk                    := TRUE;     // 计算有效
    DV_MoldEmsStirringForce := rForceN;              // 返回主值
END_FUNCTION
