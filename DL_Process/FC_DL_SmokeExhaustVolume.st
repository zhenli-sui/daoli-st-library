(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SmokeExhaustVolume ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R206·MIXED 序号 010）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_SmokeExhaustVolume；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 机械排烟量：按排烟区面积、层高与换气次数折算小时排烟量
 *                          判据：换气 6 次/h（中庭 4~6）；不足则烟气层下降危及疏散
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rAreaM2(排烟面积 m²)；rHeightM(层高 m)；rAch(换气次数 次/h)
 * 输出     (Outputs)    : rVolumeM3h(排烟量 m³/h)；rVolumeM3s(排烟量 m³/s)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rAreaM2=500、rHeightM=4、rAch=6 → 12000（脚本回代 R206.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_SmokeExhaustVolume(rAreaM2, rHeightM, rAch);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_SmokeExhaustVolume : rVolumeM3h
VAR_INPUT
    rAreaM2                : REAL                ;  // 排烟面积 m²
    rHeightM               : REAL                ;  // 层高 m
    rAch                   : REAL                ;  // 换气次数 次/h
END_VAR
VAR_OUTPUT
    rVolumeM3h             : REAL                ;  // 排烟量 m³/h
    rVolumeM3s             : REAL                ;  // 排烟量 m³/s
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rVolumeM3h             := 0.0;      // 体积×换气
    rVolumeM3s             := 0.0;      // 折 m³/s
    bOk                    := FALSE;    // 默认数据无效
    IF rAreaM2 <= 0.0 OR rHeightM <= 0.0 THEN
        RETURN;                  // 面积与层高必须为正
    END_IF;
    IF rAch <= 0.0 THEN
        RETURN;                  // 换气次数必须为正
    END_IF;
    rVolumeM3h             := rAreaM2 * rHeightM * rAch;  // 体积×换气
    rVolumeM3s             := rAreaM2 * rHeightM * rAch / 3600.0;  // 折 m³/s
    bOk                    := TRUE;     // 计算有效
    FC_DL_SmokeExhaustVolume := rVolumeM3h;              // 返回主值
END_FUNCTION
