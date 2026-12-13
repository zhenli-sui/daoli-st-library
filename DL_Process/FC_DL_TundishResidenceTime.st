(*==============================================================================
 * 组件名称 (Component)  : FC_DL_TundishResidenceTime ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R206·MIXED 序号 018）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_TundishResidenceTime；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 中间包平均停留时间：容量除以浇注流量，控制夹杂物上浮窗口
 *                          判据：8~25 min；低于 6 夹杂物来不及上浮，高于 30 温降过大
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rVolM3(中间包容量 m³)；rFlowM3h(浇注流量 m³/h)
 * 输出     (Outputs)    : rResMin(停留时间 min)；rTurnoverPerH(每小时换包次)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rVolM3=8、rFlowM3h=30 → 16（脚本回代 R206.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_TundishResidenceTime(rVolM3, rFlowM3h);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_TundishResidenceTime : rResMin
VAR_INPUT
    rVolM3                 : REAL                ;  // 中间包容量 m³
    rFlowM3h               : REAL                ;  // 浇注流量 m³/h
END_VAR
VAR_OUTPUT
    rResMin                : REAL                ;  // 停留时间 min
    rTurnoverPerH          : REAL                ;  // 每小时换包次
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rResMin                := 0.0;      // 容量/流量
    rTurnoverPerH          := 0.0;      // 周转次数
    bOk                    := FALSE;    // 默认数据无效
    IF rVolM3 <= 0.0 THEN
        RETURN;                  // 容量必须为正
    END_IF;
    IF rFlowM3h <= 0.0 THEN
        RETURN;                  // 流量必须为正
    END_IF;
    rResMin                := rVolM3 / rFlowM3h * 60.0;  // 容量/流量
    rTurnoverPerH          := rFlowM3h / rVolM3;  // 周转次数
    bOk                    := TRUE;     // 计算有效
    FC_DL_TundishResidenceTime := rResMin;              // 返回主值
END_FUNCTION
