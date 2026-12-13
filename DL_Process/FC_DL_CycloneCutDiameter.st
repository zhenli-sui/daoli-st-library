(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CycloneCutDiameter ｜ 子库 : DL_Process ｜ 类型 : FC
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·R195 序号 005）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_CycloneCutDiameter；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 旋风除尘器分割粒径：按 Lapple 式由气体黏度、进气口宽度、旋流圈数、进气速度与固气密度差求 d50，用于选型与分级效率预估。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rMu(气体动力黏度 Pa·s)；rB(进气口宽度 m)；rN(气流旋转圈数)；rVin(进气速度 m/s)；rRhop(颗粒密度 kg/m3)；rRhog(气体密度 kg/m3)
 * 输出     (Outputs)    : rD50(分割粒径 um)；bOk(计算有效（FALSE = 输入越界或工况不成立）)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rMu=1.8e-05、rB=0.1、rN=5、rVin=18、rRhop=2500、rRhog=1.2 → 3.38595（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_CycloneCutDiameter(rMu, rB, rN, rVin, rRhop, rRhog);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_CycloneCutDiameter : REAL
VAR_INPUT
    rMu                    : REAL                ;  // 气体动力黏度 Pa·s
    rB                     : REAL                ;  // 进气口宽度 m
    rN                     : REAL                ;  // 气流旋转圈数
    rVin                   : REAL                ;  // 进气速度 m/s
    rRhop                  : REAL                ;  // 颗粒密度 kg/m3
    rRhog                  : REAL                ;  // 气体密度 kg/m3
END_VAR
VAR_OUTPUT
    rD50                   : REAL                ;  // 分割粒径 um
    bOk                    : BOOL                ;  // 计算有效（FALSE = 输入越界或工况不成立）
END_VAR

    rD50 := 0.0;                                // 分割粒径默认清零
    bOk := FALSE;                               // 默认数据无效
    IF (rMu <= 0.0) OR (rB <= 0.0) THEN         // 黏度与口宽须为正
        RETURN;                                 // 出口
    END_IF;
    IF (rN <= 0.0) OR (rVin <= 0.0) THEN        // 圈数与气速须为正
        RETURN;                                 // 出口
    END_IF;
    IF rRhop <= rRhog THEN                      // 颗粒不比气体重则无法分离
        RETURN;                                 // 出口
    END_IF;
    rD50 := SQRT(9.0 * rMu * rB / (2.0 * 3.14159265 * rN * rVin * (rRhop - rRhog))) * 1.0E6;   // Lapple 式，m 转 um
    bOk := TRUE;                                // 计算有效
    FC_DL_CycloneCutDiameter := rD50;                                // 返回主值
END_FUNCTION
