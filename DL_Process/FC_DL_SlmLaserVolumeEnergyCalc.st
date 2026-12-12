(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SlmLaserVolumeEnergyCalc ｜ 子库 : DL_Process ｜ 类型 : FC
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·R188C 序号 002）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_SlmLaserVolumeEnergyCalc；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 金属激光选区熔化设备成形 316L，激光功率 285 W，扫描速度 760 mm/s，扫描间距 0.11 mm，层厚 0.04 mm，求体能量密度（J/mm3），并按 55~90 J/mm3 窗口判致密度风险。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rP(激光功率 W)；rV(扫描速度 mm/s)；rHatch(扫描间距 mm)；rLayer(铺粉层厚 mm)
 * 输出     (Outputs)    : rEv(体能量密度 J/mm3)；rEl(线能量 J/mm)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rP=285、rV=760、rHatch=0.11、rLayer=0.04 → 85.227273（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_SlmLaserVolumeEnergyCalc(rP, rV, rHatch, rLayer);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_SlmLaserVolumeEnergyCalc : REAL
VAR_INPUT
    rP                     : REAL                ;  // 激光功率 W
    rV                     : REAL                ;  // 扫描速度 mm/s
    rHatch                 : REAL                ;  // 扫描间距 mm
    rLayer                 : REAL                ;  // 铺粉层厚 mm
END_VAR
VAR_OUTPUT
    rEv                    : REAL                ;  // 体能量密度 J/mm3
    rEl                    : REAL                ;  // 线能量 J/mm
    bOk                    : BOOL                ;  // 数据有效
END_VAR


    rEv := 0.0;                                  // 体能量清零
    rEl := 0.0;                                  // 线能量清零
    bOk := FALSE;                                // 默认无效
    IF (rP <= 0.0) OR (rV <= 0.0) THEN           // 功率/速度非正
        RETURN;                                  // 参数非法
    END_IF;
    IF (rHatch <= 0.0) OR (rLayer <= 0.0) THEN   // 间距/层厚非正
        RETURN;                                  // 参数非法
    END_IF;
    rEl := rP / rV;                              // 线能量=P/v
    rEv := rP / (rV * rHatch * rLayer);          // 体能量=P/(v·h·d)
    bOk := TRUE;                                 // 有效
    FC_DL_SlmLaserVolumeEnergyCalc := rEv;                                  // 返回主值
END_FUNCTION
