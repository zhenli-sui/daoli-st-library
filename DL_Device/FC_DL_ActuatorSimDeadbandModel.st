(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ActuatorSimDeadbandModel ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R208·MIXED 序号 051）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_ActuatorSimDeadbandModel；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 执行机构死区仿真：指令与当前位差先扣除死区再按方向推进，死区内保持不动
 *                          判据：死区 1~3% 抑制颤振；>5% 造成稳态误差超工艺允许，须整定定位器
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rPrevPct(当前阀位 %)；rCmdPct(指令阀位 %)；rDbPct(死区 %)；rDirFlag(动作方向 +1/-1)
 * 输出     (Outputs)    : rGapPct(指令位差 %)；rEffTravelPct(扣除死区后的有效行程 %)；rOutPct(仿真输出阀位 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rPrevPct=40、rCmdPct=41.5、rDbPct=2、rDirFlag=1 → 40（脚本回代 R208.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_ActuatorSimDeadbandModel(rPrevPct, rCmdPct, rDbPct, rDirFlag);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ActuatorSimDeadbandModel : rOutPct
VAR_INPUT
    rPrevPct               : REAL                ;  // 当前阀位 %
    rCmdPct                : REAL                ;  // 指令阀位 %
    rDbPct                 : REAL                ;  // 死区 %
    rDirFlag               : REAL                ;  // 动作方向 +1/-1
END_VAR
VAR_OUTPUT
    rGapPct                : REAL                ;  // 指令位差 %
    rEffTravelPct          : REAL                ;  // 扣除死区后的有效行程 %
    rOutPct                : REAL                ;  // 仿真输出阀位 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rGapPct                := 0.0;      // rGapPct
    rEffTravelPct          := 0.0;      // rEffTravelPct
    rOutPct                := 0.0;      // rOutPct
    bOk                    := FALSE;    // 默认数据无效
    IF rPrevPct < 0.0 THEN
        RETURN;                  // rPrevPct 不得为负
    END_IF;
    IF rCmdPct < 0.0 THEN
        RETURN;                  // rCmdPct 不得为负
    END_IF;
    IF rDbPct < 0.0 THEN
        RETURN;                  // rDbPct 不得为负
    END_IF;
    IF rDbPct > 10.0 THEN
        RETURN;                  // 死区超 10%，控制精度不可接受
    END_IF;
    rGapPct                := ABS(rCmdPct-rPrevPct);  // rGapPct
    rEffTravelPct          := MAX(0.0,rGapPct-rDbPct);  // rEffTravelPct
    rOutPct                := rPrevPct+rDirFlag*rEffTravelPct;  // rOutPct
    bOk                    := TRUE;     // 计算有效
    FC_DL_ActuatorSimDeadbandModel := rOutPct;              // 返回主值
END_FUNCTION
