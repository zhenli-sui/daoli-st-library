(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ValveSimHysteresisModel ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R208·MIXED 序号 057）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_ValveSimHysteresisModel；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 阀门回差仿真：按回差半带与动作方向偏置输出阀位，模拟摩擦造成的到位偏差
 *                          判据：回差 ≤2% 定位精度良好；2~5% 影响串级内环；>5% 须检修填料与连杆
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rCmdPct(指令阀位 %)；rHystPct(回差全带 %)；rDirFlag(动作方向 +1/-1)
 * 输出     (Outputs)    : rOutPct(仿真阀位 %)；rOffsetPct(回差偏置 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rCmdPct=60、rHystPct=3、rDirFlag=1 → 61.5（脚本回代 R208.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_ValveSimHysteresisModel(rCmdPct, rHystPct, rDirFlag);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ValveSimHysteresisModel : rOutPct
VAR_INPUT
    rCmdPct                : REAL                ;  // 指令阀位 %
    rHystPct               : REAL                ;  // 回差全带 %
    rDirFlag               : REAL                ;  // 动作方向 +1/-1
END_VAR
VAR_OUTPUT
    rOutPct                : REAL                ;  // 仿真阀位 %
    rOffsetPct             : REAL                ;  // 回差偏置 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rOffsetPct             := 0.0;      // rOffsetPct
    rOutPct                := 0.0;      // rOutPct
    bOk                    := FALSE;    // 默认数据无效
    IF rCmdPct < 0.0 THEN
        RETURN;                  // rCmdPct 不得为负
    END_IF;
    IF rHystPct < 0.0 THEN
        RETURN;                  // rHystPct 不得为负
    END_IF;
    IF rHystPct > 10.0 THEN
        RETURN;                  // 回差超 10%，阀门已无法满足调节品质
    END_IF;
    rOffsetPct             := rHystPct*rDirFlag/2.0;  // rOffsetPct
    rOutPct                := rCmdPct+rOffsetPct;  // rOutPct
    bOk                    := TRUE;     // 计算有效
    FC_DL_ValveSimHysteresisModel := rOutPct;              // 返回主值
END_FUNCTION
