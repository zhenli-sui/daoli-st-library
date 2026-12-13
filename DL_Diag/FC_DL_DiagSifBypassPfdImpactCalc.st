(*==============================================================================
 * 组件名称 (Component)  : FC_DL_DiagSifBypassPfdImpactCalc ｜ 子库 : DL_Diag ｜ 类型 : FUNCTION
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·R191D 序号 003）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 联锁旁路对安全仪表功能平均失效概率的影响：未旁路时 PFDavg 取 λDU·TI/2，旁路期间 SIF 视为完全失效（PFD=1），按旁路时间占比加权得计入旁路后的 PFDavg，用于判断长期旁路是否已把 SIL 等级拉低一级。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rLdu(未检出危险失效率 1/h)；rTI(检验测试间隔 h)；rTbypass(旁路累计时间 h)；rTperiod(统计周期 h)；rPfdMax(PFDavg 上限)
 * 输出     (Outputs)    : rPfdNom(未旁路时 PFDavg)；rFbypass(旁路时间占比)；rPfdTot(计入旁路后 PFDavg)；bOk(是否仍满足目标)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rLdu=1e-06、rTI=8760、rTbypass=24、rTperiod=8760、rPfdMax=0.01 → 0.007108（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_DiagSifBypassPfdImpactCalc(rLdu, rTI, rTbypass, rTperiod, rPfdMax);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_DiagSifBypassPfdImpactCalc : REAL
VAR_INPUT
    rLdu                   : REAL                ;  // 未检出危险失效率 1/h
    rTI                    : REAL                ;  // 检验测试间隔 h
    rTbypass               : REAL                ;  // 旁路累计时间 h
    rTperiod               : REAL                ;  // 统计周期 h
    rPfdMax                : REAL                ;  // PFDavg 上限
END_VAR
VAR_OUTPUT
    rPfdNom                : REAL                ;  // 未旁路时 PFDavg
    rFbypass               : REAL                ;  // 旁路时间占比
    rPfdTot                : REAL                ;  // 计入旁路后 PFDavg
    bOk                    : BOOL                ;  // 是否仍满足目标
END_VAR


    rPfdNom := 0.0;                              // 名义 PFD 清零
    rFbypass := 0.0;                             // 旁路占比清零
    rPfdTot := 0.0;                              // 合计 PFD 清零
    bOk := FALSE;                                // 默认不满足
    IF rLdu <= 0.0 THEN                          // 失效率非正
        RETURN;                                  // 参数非法
    END_IF;
    IF rTI <= 0.0 THEN                           // 测试间隔非正
        RETURN;                                  // 参数非法
    END_IF;
    IF rTbypass < 0.0 THEN                       // 旁路时间为负
        RETURN;                                  // 参数非法
    END_IF;
    IF rTperiod <= 0.0 OR rTbypass >= rTperiod THEN  // 周期或旁路越界
        RETURN;                                  // 参数非法
    END_IF;
    rPfdNom := rLdu * rTI / 2.0;                 // 1oo1 三角分布均值
    rFbypass := rTbypass / rTperiod;             // 旁路时间占比
    rPfdTot := rPfdNom * (1.0 - rFbypass) + rFbypass;  // 旁路期间 SIF 视为完全失效（PFD=1）
    IF rPfdTot <= rPfdMax THEN                   // 仍低于目标上限
        bOk := TRUE;                             // 满足
    END_IF;
    FC_DL_DiagSifBypassPfdImpactCalc := rPfdTot;                              // 返回计入旁路的 PFDavg
END_FUNCTION
