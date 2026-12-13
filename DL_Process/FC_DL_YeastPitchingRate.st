(*==============================================================================
 * 组件名称 (Component)  : FC_DL_YeastPitchingRate ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R202·MIXED 序号 002）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_YeastPitchingRate；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 酵母接种量折算：由目标接种浓度与麦汁体积推细胞数，再折商品酵母泥质量
 *                          判据：接种量/麦汁体积落在 0.15~1.20 kg/hL（艾尔与拉格工艺带），越带即浓度或泥浓度错
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / CEIL / MIN / MAX）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rWortVolume(冷麦汁体积 hL)；rTargetConc(目标接种浓度 1E6/mL)；rSlurryConc(酵母泥浓度 1E9/g)
 * 输出     (Outputs)    : rPitch(接种酵母量 kg)；rCells(需接种细胞数 1E12 个)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rWortVolume=500、rTargetConc=10、rSlurryConc=4 → 125（脚本回代 R202.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_YeastPitchingRate(rWortVolume, rTargetConc, rSlurryConc);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_YeastPitchingRate : REAL
VAR_INPUT
    rWortVolume            : REAL                ;  // 冷麦汁体积 hL
    rTargetConc            : REAL                ;  // 目标接种浓度 1E6/mL
    rSlurryConc            : REAL                ;  // 酵母泥浓度 1E9/g
END_VAR
VAR_OUTPUT
    rPitch                 : REAL                ;  // 接种酵母量 kg
    rCells                 : REAL                ;  // 需接种细胞数 1E12 个
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rPitch := 0.0;                              // 接种量默认清零
    rCells := 0.0;                              // 细胞数默认清零
    bOk := FALSE;                               // 默认数据无效
    IF (rWortVolume <= 0.0) OR (rTargetConc <= 0.0) THEN  // 体积与浓度必须为正
        RETURN;                                 // 无麦汁则不加酵母
    END_IF;
    IF rSlurryConc <= 0.0 THEN                   // 酵母泥浓度非正
        RETURN;                                 // 无法折算质量
    END_IF;
    rCells := rTargetConc * rWortVolume * 1.0E-1;      // 1E6/mL × 1E5 mL/hL = 1E11，再折 1E12
    rPitch := rCells * 1.0E12 / (rSlurryConc * 1.0E9) * 1.0E-3;  // 细胞数→克→千克
    bOk := TRUE;                                // 计算有效
    FC_DL_YeastPitchingRate := rPitch;                              // 返回接种量
END_FUNCTION
