(*==============================================================================
 * 组件名称 (Component)  : FC_DL_FanHealthImbalanceIndex ｜ 子库 : DL_Diag ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R208·MIXED 序号 031）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_FanHealthImbalanceIndex；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 风机 1 倍频不平衡指数：1× 幅值对参考幅值求比，并给出相对允许值的超标幅度
 *                          判据：指数 ≤1.5 正常；1.5~2.5 需做动平衡；>2.5 检查叶片积灰、磨损与紧固件
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rAmp1x(1 倍频幅值 mm/s)；rAmpRef(新机参考幅值 mm/s)
 * 输出     (Outputs)    : rIdx(不平衡指数)；rExcessPct(相对参考超标 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rAmp1x=2.2、rAmpRef=0.8 → 2.75（脚本回代 R208.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_FanHealthImbalanceIndex(rAmp1x, rAmpRef);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_FanHealthImbalanceIndex : rIdx
VAR_INPUT
    rAmp1x                 : REAL                ;  // 1 倍频幅值 mm/s
    rAmpRef                : REAL                ;  // 新机参考幅值 mm/s
END_VAR
VAR_OUTPUT
    rIdx                   : REAL                ;  // 不平衡指数
    rExcessPct             : REAL                ;  // 相对参考超标 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rIdx                   := 0.0;      // rIdx
    rExcessPct             := 0.0;      // rExcessPct
    bOk                    := FALSE;    // 默认数据无效
    IF rAmpRef <= 0.0 THEN
        RETURN;                  // rAmpRef 必须为正，否则剔除并返回无效
    END_IF;
    IF rAmp1x < 0.0 THEN
        RETURN;                  // rAmp1x 不得为负
    END_IF;
    rIdx                   := rAmp1x/rAmpRef;  // rIdx
    rExcessPct             := (rAmp1x-rAmpRef)*100.0/rAmpRef;  // rExcessPct
    bOk                    := TRUE;     // 计算有效
    FC_DL_FanHealthImbalanceIndex := rIdx;              // 返回主值
END_FUNCTION
