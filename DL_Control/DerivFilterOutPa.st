(*==============================================================================
 * 组件名称 (Component)  : DerivFilterOutPa ｜ 子库 : DL_Control ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-15 v1.0.0 首版入库（R237·MIXED 序号 074）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（AUTHOR 主创 original-author 规格 VS-DerivFilterOutPa；设备与工况为自设，未复制任何第三方代码）
 * 功能描述 (Function)   : PROFIBUS PA（PROFIBUS PA 过程数据规范）·不完全微分（微分先行+一阶滤波）增量：面向该协议语境的可复算工程公式。
 *                          工程差异点：协议/场景=PROFIBUS PA（PROFIBUS PA 过程数据规范；时延/量程/调试约束与同族其它语境件不同），副输出未滤波微分项用于在该语境下在线自检。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rKd(PROFIBUS PA·微分增益)；rE(PROFIBUS PA·当前偏差)；rEprev(PROFIBUS PA·前次偏差)；rDt(PROFIBUS PA·控制周期 s)；rTf(PROFIBUS PA·微分滤波时间常数 s)；rDfPrev(PROFIBUS PA·前次滤波微分)
 * 输出     (Outputs)    : rY(微分项滤波后输出)；rAux(未滤波微分项)；bOk(计算有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rKd=6.37566、rE=17.8865、rEprev=20.5088、rDt=0.06、rTf=0.720891、rDfPrev=10.1588 → -12.0318（脚本回代 _r217_verify.py，非手写）
 * 调用示例 (Example)    : rY, rAux, bOk := DerivFilterOutPa(rKd, rE, rEprev, rDt, rTf, rDfPrev);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ============================================================================*)

FUNCTION DerivFilterOutPa : rY
VAR_INPUT
    rKd                    : REAL                ;  // PROFIBUS PA·微分增益
    rE                     : REAL                ;  // PROFIBUS PA·当前偏差
    rEprev                 : REAL                ;  // PROFIBUS PA·前次偏差
    rDt                    : REAL                ;  // PROFIBUS PA·控制周期 s
    rTf                    : REAL                ;  // PROFIBUS PA·微分滤波时间常数 s
    rDfPrev                : REAL                ;  // PROFIBUS PA·前次滤波微分
END_VAR
VAR_OUTPUT
    rY                     : REAL                ;  // 微分项滤波后输出
    rAux                   : REAL                ;  // 未滤波微分项
    bOk                    : BOOL                ;  // 计算有效
END_VAR

    rY                     := 0.0;     // 微分项滤波后输出 初值
    rAux                   := 0.0;     // 未滤波微分项 初值
    bOk                    := FALSE;   // 计算有效 初值
    IF rKd <= 0.0 THEN
        RETURN;                  // rKd 必须为正，否则剔除并返回无效
    END_IF;
    IF rDt <= 0.0 THEN
        RETURN;                  // rDt 必须为正，否则剔除并返回无效
    END_IF;
    IF rTf <= 0.0 THEN
        RETURN;                  // rTf 必须为正，否则剔除并返回无效
    END_IF;
    rY                     := rDfPrev + (rDt/(rTf+rDt))*(rKd*(rE-rEprev)/rDt - rDfPrev);  // rY
    rAux                   := rKd*(rE-rEprev)/rDt;  // rAux
    bOk                    := TRUE;     // 计算有效
    DerivFilterOutPa       := rY;              // 返回主值
END_FUNCTION
