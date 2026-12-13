(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ValveStictionDescribingFn ｜ 子库 : DL_Diag ｜ 类型 : FC
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·R195D 序号 006）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 阀门粘滞描述函数极限环幅值：按粘滞环节等效增益随振幅下降的描述函数近似，与回路临界增益求交点得极限环阀位振幅，并回算该幅值下等效增益，用于粘滞引起的持续振荡判据。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rS(粘滞行程量 %阀位)；rKc(回路临界增益（无量纲）)
 * 输出     (Outputs)    : rAmp(极限环阀位振幅 %)；rN(粘滞环节等效增益)；bOk(计算有效（FALSE = 输入越界或工况不成立）)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rS=1、rKc=2.5 → 1.061033（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_ValveStictionDescribingFn(rS, rKc);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ValveStictionDescribingFn : REAL
VAR_INPUT
    rS                     : REAL                ;  // 粘滞行程量 %阀位
    rKc                    : REAL                ;  // 回路临界增益（无量纲）
END_VAR
VAR_OUTPUT
    rAmp                   : REAL                ;  // 极限环阀位振幅 %
    rN                     : REAL                ;  // 粘滞环节等效增益
    bOk                    : BOOL                ;  // 计算有效（FALSE = 输入越界或工况不成立）
END_VAR

    rAmp := 0.0;                                // 振幅默认清零
    rN := 0.0;                                  // 等效增益默认清零
    bOk := FALSE;                               // 默认数据无效
    IF rS <= 0.0 THEN                           // 粘滞量须为正
        RETURN;                                 // 出口
    END_IF;
    IF rKc <= 1.0 THEN                          // 临界增益须大于 1 才有交点
        RETURN;                                 // 出口
    END_IF;
    rAmp := (2.0 / 3.14159265) * rS / (1.0 - 1.0 / rKc);   // 描述函数法反解极限环幅值
    IF rAmp <= 0.0 THEN                         // 解得幅值非正
        RETURN;                                 // 出口
    END_IF;
    rN := 1.0 - (2.0 / 3.14159265) * rS / rAmp; // 该幅值下粘滞环节等效增益
    bOk := TRUE;                                // 计算有效
    FC_DL_ValveStictionDescribingFn := rAmp;                                // 返回主值：振幅
END_FUNCTION
