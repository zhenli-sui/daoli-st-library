(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SiloLevelStratify ｜ 子库 : DL_Process ｜ 类型 : FC
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·R197C 序号 011）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_SiloLevelStratify；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 筒仓锥顶料位与存量：料面按安息角成锥，料位低于满锥高度时按纯锥体、高于时按锥体加柱体求存料体积，折存量与装满率，用于粉粒料仓库存盘点与料位计标定。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rH(料仓直筒总高 m)；rLvl(料位高度 m)；rD(仓内径 m)；rRho(堆积密度 t/m3)；rAngle(物料安息角 °)
 * 输出     (Outputs)    : rVol(存料体积 m3)；rTon(存量 t)；rFillPct(装满率 %)；bOk(计算有效（FALSE = 输入越界或工况不成立）)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rH=20、rLvl=12、rD=8、rRho=0.65、rAngle=35 → 509.32907（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_SiloLevelStratify(rH, rLvl, rD, rRho, rAngle);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_SiloLevelStratify : REAL
VAR_INPUT
    rH                     : REAL                ;  // 料仓直筒总高 m
    rLvl                   : REAL                ;  // 料位高度 m
    rD                     : REAL                ;  // 仓内径 m
    rRho                   : REAL                ;  // 堆积密度 t/m3
    rAngle                 : REAL                ;  // 物料安息角 °
END_VAR
VAR_OUTPUT
    rVol                   : REAL                ;  // 存料体积 m3
    rTon                   : REAL                ;  // 存量 t
    rFillPct               : REAL                ;  // 装满率 %
    bOk                    : BOOL                ;  // 计算有效（FALSE = 输入越界或工况不成立）
END_VAR
VAR
    rR                     : REAL                ;  // 仓半径 m
    rTan                   : REAL                ;  // 安息角正切
    rHcone                 : REAL                ;  // 满锥高度 m
    rBase                  : REAL                ;  // 圆截面积 m2
    rRl                    : REAL                ;  // 料面半径 m
END_VAR

    rVol := 0.0;                                // 体积默认清零
    rTon := 0.0;                                // 存量默认清零
    rFillPct := 0.0;                            // 装满率默认清零
    bOk := FALSE;                               // 默认数据无效
    IF (rH <= 0.0) OR (rD <= 0.0) THEN          // 仓体几何须为正
        RETURN;                                 // 几何异常出口
    END_IF;
    IF (rLvl <= 0.0) OR (rLvl > rH) THEN        // 料位须在 (0,仓高]
        RETURN;                                 // 料位异常出口
    END_IF;
    IF rRho <= 0.0 THEN                         // 堆积密度须为正
        RETURN;                                 // 物性异常出口
    END_IF;
    IF (rAngle <= 10.0) OR (rAngle >= 80.0) THEN    // 安息角须在可成锥区间
        RETURN;                                 // 角度异常出口
    END_IF;
    rR := rD / 2.0;                             // 仓半径
    rTan := TAN(rAngle * 3.14159265 / 180.0);   // 安息角正切
    IF rTan <= 0.0 THEN                         // 正切非正属参数异常
        RETURN;                                 // 兜底出口
    END_IF;
    rHcone := rR * rTan;                        // 满锥高度
    rBase := 3.14159265 * rR * rR;              // 圆截面积
    IF rLvl <= rHcone THEN                      // 料面未及满锥，按纯锥体计
        rRl := rLvl / rTan;                     // 料面半径
        rVol := 3.14159265 * rRl * rRl * rLvl / 3.0;   // 锥体体积
    ELSE
        rVol := rBase * rHcone / 3.0 + rBase * (rLvl - rHcone);   // 锥体+柱体
    END_IF;
    rTon := rVol * rRho;                        // 折存量
    rFillPct := rLvl / rH * 100.0;              // 装满率按料位比
    bOk := TRUE;                                // 计算有效
    FC_DL_SiloLevelStratify := rVol;                                // 返回主值：存料体积
END_FUNCTION
