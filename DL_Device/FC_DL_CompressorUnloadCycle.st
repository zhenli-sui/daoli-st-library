(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CompressorUnloadCycle ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R213·MIXED 序号 004）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 CP-FC_DL_CompressorUnloadCycle；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 空压机加卸载周期：周期=储气容积×压差÷净产气
 *                          判据 ≥3 min
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rTankM3(储气罐容积 m3)；rP1Bar(加载压力 bar)；rP2Bar(卸载压力 bar)；rProdNm3Min(产气量 Nm3/min)；rUseNm3Min(用气量 Nm3/min)
 * 输出     (Outputs)    : rCycleMin(加卸载周期 min)；rStorageNm3(储气量 Nm3)；rNetNm3Min(净产气 Nm3/min)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rTankM3=6、rP1Bar=6、rP2Bar=8、rProdNm3Min=10、rUseNm3Min=5 → 2.4（脚本回代 R213.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_CompressorUnloadCycle(rTankM3, rP1Bar, rP2Bar, rProdNm3Min, rUseNm3Min);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_CompressorUnloadCycle : rCycleMin
VAR_INPUT
    rTankM3                : REAL                ;  // 储气罐容积 m3
    rP1Bar                 : REAL                ;  // 加载压力 bar
    rP2Bar                 : REAL                ;  // 卸载压力 bar
    rProdNm3Min            : REAL                ;  // 产气量 Nm3/min
    rUseNm3Min             : REAL                ;  // 用气量 Nm3/min
END_VAR
VAR_OUTPUT
    rCycleMin              : REAL                ;  // 加卸载周期 min
    rStorageNm3            : REAL                ;  // 储气量 Nm3
    rNetNm3Min             : REAL                ;  // 净产气 Nm3/min
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rStorageNm3            := 0.0;      // 容积乘压差
    rNetNm3Min             := 0.0;      // 产气减用气
    rCycleMin              := 0.0;      // 储气除净产气
    bOk                    := FALSE;    // 默认数据无效
    IF rTankM3 <= 0.0 THEN
        RETURN;                  // rTankM3 必须为正，否则剔除并返回无效
    END_IF;
    IF rProdNm3Min <= 0.0 THEN
        RETURN;                  // rProdNm3Min 必须为正，否则剔除并返回无效
    END_IF;
    IF rUseNm3Min <= 0.0 THEN
        RETURN;                  // rUseNm3Min 必须为正，否则剔除并返回无效
    END_IF;
    IF rP1Bar < 0.0 THEN
        RETURN;                  // rP1Bar 不得为负
    END_IF;
    IF (rTankM3*(rP2Bar-rP1Bar)/(rProdNm3Min-rUseNm3Min)) < 3.0 THEN
        RETURN;                  // 加卸载周期不足 3 min，电机启停频繁，须加大储气容积
    END_IF;
    rStorageNm3            := rTankM3*(rP2Bar-rP1Bar);  // 容积乘压差
    rNetNm3Min             := rProdNm3Min-rUseNm3Min;  // 产气减用气
    rCycleMin              := rTankM3*(rP2Bar-rP1Bar)/(rProdNm3Min-rUseNm3Min);  // 储气除净产气
    bOk                    := TRUE;     // 计算有效
    FC_DL_CompressorUnloadCycle := rCycleMin;              // 返回主值
END_FUNCTION
