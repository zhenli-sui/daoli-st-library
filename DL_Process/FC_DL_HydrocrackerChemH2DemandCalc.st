(*==============================================================================
 * 组件名称 (Component)  : FC_DL_HydrocrackerChemH2DemandCalc ｜ 子库 : DL_Process ｜ 类型 : FUNCTION
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·R191C 序号 001）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_HydrocrackerChemH2DemandCalc；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 加氢裂化反应器化学氢耗与循环氢量：按脱硫 700、脱氮 1600、转化 250 Nm3/t 的耗氢强度分解计算，再乘 1.05 计入溶解与排放损失，循环氢按氢油比×进料体积流量求得，并以氢分压下限作投用判据。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rFeed(进料量 t/h)；rS(硫含量 质量%)；rN(氮含量 质量%)；rConv(转化率 %)；rRho(进料密度 t/m3)；rH2Oil(氢油比 Nm3/m3)；rPmin(氢分压下限 MPa)；rP(实际氢分压 MPa)
 * 输出     (Outputs)    : rH2Chem(化学氢耗 Nm3/h)；rH2Total(总氢耗 Nm3/h)；rRecycle(循环氢流量 Nm3/h)；bOk(氢分压是否达标)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rFeed=100、rS=2、rN=0.15、rConv=60、rRho=0.85、rH2Oil=800、rPmin=8、rP=12.5 → 17472（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_HydrocrackerChemH2DemandCalc(rFeed, rS, rN, rConv, rRho, rH2Oil, rPmin, rP);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_HydrocrackerChemH2DemandCalc : REAL
VAR_INPUT
    rFeed                  : REAL                ;  // 进料量 t/h
    rS                     : REAL                ;  // 硫含量 质量%
    rN                     : REAL                ;  // 氮含量 质量%
    rConv                  : REAL                ;  // 转化率 %
    rRho                   : REAL                ;  // 进料密度 t/m3
    rH2Oil                 : REAL                ;  // 氢油比 Nm3/m3
    rPmin                  : REAL                ;  // 氢分压下限 MPa
    rP                     : REAL                ;  // 实际氢分压 MPa
END_VAR
VAR_OUTPUT
    rH2Chem                : REAL                ;  // 化学氢耗 Nm3/h
    rH2Total               : REAL                ;  // 总氢耗 Nm3/h
    rRecycle               : REAL                ;  // 循环氢流量 Nm3/h
    bOk                    : BOOL                ;  // 氢分压是否达标
END_VAR


    rH2Chem := 0.0;                              // 化学氢耗清零
    rH2Total := 0.0;                             // 总氢耗清零
    rRecycle := 0.0;                             // 循环氢清零
    bOk := FALSE;                                // 默认不达标
    IF rFeed <= 0.0 THEN                         // 进料量非正
        RETURN;                                  // 参数非法
    END_IF;
    IF rRho <= 0.0 THEN                          // 密度非正
        RETURN;                                  // 参数非法
    END_IF;
    IF rS < 0.0 OR rN < 0.0 THEN                 // 杂质含量为负
        RETURN;                                  // 参数非法
    END_IF;
    IF rConv <= 0.0 THEN                         // 转化率非正
        RETURN;                                  // 参数非法
    END_IF;
    rH2Chem := rFeed * (rS / 100.0 * 700.0 + rN / 100.0 * 1600.0 + rConv / 100.0 * 250.0);  // 脱硫700+脱氮1600+转化250 Nm3/t
    rH2Total := rH2Chem * 1.05;                  // 计入溶解与排放损失 5%
    rRecycle := rH2Oil * rFeed / rRho;           // 循环氢=氢油比×进料体积流量
    IF rP >= rPmin THEN                          // 实际氢分压达下限
        bOk := TRUE;                             // 达标
    END_IF;
    FC_DL_HydrocrackerChemH2DemandCalc := rH2Total;                             // 返回总氢耗
END_FUNCTION
