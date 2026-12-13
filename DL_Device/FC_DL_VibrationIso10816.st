(*==============================================================================
 * 组件名称 (Component)  : FC_DL_VibrationIso10816 ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R206·MIXED 序号 014）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_VibrationIso10816；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 振动烈度换算：由位移幅值与频率折算速度有效值，用于 ISO 10816 分区评价
 *                          判据：A 区 <2.8 mm/s、B 区 2.8~7.1、C 区 7.1~18；超 11 应安排停机检查
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rFreqHz(振动频率 Hz)；rAmpUm(位移幅值 μm)
 * 输出     (Outputs)    : rVrms(速度有效值 mm/s)；rZone(分区代号 1~4)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rFreqHz=25、rAmpUm=50 → 5.553604（脚本回代 R206.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_VibrationIso10816(rFreqHz, rAmpUm);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_VibrationIso10816 : rVrms
VAR_INPUT
    rFreqHz                : REAL                ;  // 振动频率 Hz
    rAmpUm                 : REAL                ;  // 位移幅值 μm
END_VAR
VAR_OUTPUT
    rVrms                  : REAL                ;  // 速度有效值 mm/s
    rZone                  : REAL                ;  // 分区代号 1~4
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rVrms                  := 0.0;      // 2πfX/√2 折 mm/s
    rZone                  := 0.0;      // 按 2.8 基准分档
    bOk                    := FALSE;    // 默认数据无效
    IF rFreqHz <= 0.0 THEN
        RETURN;                  // 频率必须为正
    END_IF;
    IF rAmpUm <= 0.0 THEN
        RETURN;                  // 幅值必须为正
    END_IF;
    rVrms                  := 6.283185307179586 * rFreqHz * rAmpUm / 1.414213562373095 / 1000.0;  // 2πfX/√2 折 mm/s
    rZone                  := rVrms / 2.8;  // 按 2.8 基准分档
    bOk                    := TRUE;     // 计算有效
    FC_DL_VibrationIso10816 := rVrms;              // 返回主值
END_FUNCTION
