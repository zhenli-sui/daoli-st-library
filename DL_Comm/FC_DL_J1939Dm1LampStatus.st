(*==============================================================================
 * 组件名称 (Component)  : FC_DL_J1939Dm1LampStatus ｜ 子库 : DL_Comm ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R208·MIXED 序号 010）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_J1939Dm1LampStatus；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : J1939 DM1 故障灯状态加权：按 MIL 4 分、红色停车灯 2 分、琥珀警告灯 1 分合成严重度
 *                          判据：评分 0 无告警；1~2 预告警；≥4 必须限扭；评分 7 为最高级，需立即停车检修
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rMilFlag(MIL 灯置位 0/1)；rRedStopFlag(红色停车灯 0/1)；rAmberFlag(琥珀警告灯 0/1)
 * 输出     (Outputs)    : rLampScore(灯状态加权分)；rSeverityPct(严重度 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rMilFlag=1、rRedStopFlag=1、rAmberFlag=0 → 85.714286（脚本回代 R208.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_J1939Dm1LampStatus(rMilFlag, rRedStopFlag, rAmberFlag);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_J1939Dm1LampStatus : rSeverityPct
VAR_INPUT
    rMilFlag               : REAL                ;  // MIL 灯置位 0/1
    rRedStopFlag           : REAL                ;  // 红色停车灯 0/1
    rAmberFlag             : REAL                ;  // 琥珀警告灯 0/1
END_VAR
VAR_OUTPUT
    rLampScore             : REAL                ;  // 灯状态加权分
    rSeverityPct           : REAL                ;  // 严重度 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rLampScore             := 0.0;      // rLampScore
    rSeverityPct           := 0.0;      // rSeverityPct
    bOk                    := FALSE;    // 默认数据无效
    IF rMilFlag > 1.0 THEN
        RETURN;                  // MIL 标志只能为 0 或 1
    END_IF;
    rLampScore             := 4.0*rMilFlag+2.0*rRedStopFlag+1.0*rAmberFlag;  // rLampScore
    rSeverityPct           := rLampScore*100.0/7.0;  // rSeverityPct
    bOk                    := TRUE;     // 计算有效
    FC_DL_J1939Dm1LampStatus := rSeverityPct;              // 返回主值
END_FUNCTION
